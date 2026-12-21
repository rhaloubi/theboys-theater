import mongoose, { Schema, type InferSchemaType, type Model } from "mongoose";
import { cookies } from "next/headers";
import { timingSafeEqual } from "crypto";
import { connectDB } from "@/lib/db/mongodb";
import { generateToken, sha256, verifySecret, burnPasswordCheck } from "./crypto";

/**
 * Web admin dashboard login (/admin). Credentials come from env:
 *   ADMIN_USERNAME        (default "theboys")
 *   ADMIN_PASSWORD_HASH   (from `npm run hash-admin-password -- '<password>'`)
 * The plaintext password is never stored in the repo.
 */

export const ADMIN_COOKIE = "tbt_admin";
const ADMIN_SESSION_TTL_MS = 12 * 60 * 60 * 1000; // 12 hours
const MAX_FAILURES = 5;
const LOCK_MS = 15 * 60 * 1000;

const adminSessionSchema = new Schema(
  {
    tokenHash: { type: String, required: true, unique: true },
    username: { type: String, required: true },
    ip: { type: String, default: null },
    expiresAt: { type: Date, required: true },
  },
  { timestamps: { createdAt: true, updatedAt: false }, collection: "admin_sessions" },
);
adminSessionSchema.index({ expiresAt: 1 }, { expireAfterSeconds: 0 });

type IAdminSession = InferSchemaType<typeof adminSessionSchema> & {
  _id: mongoose.Types.ObjectId;
};
const AdminSession: Model<IAdminSession> =
  mongoose.models.AdminSession ??
  mongoose.model<IAdminSession>("AdminSession", adminSessionSchema);

const throttleSchema = new Schema(
  {
    key: { type: String, required: true, unique: true },
    failures: { type: Number, default: 0 },
    lockedUntil: { type: Date, default: null },
    expiresAt: { type: Date, required: true },
  },
  { collection: "admin_login_throttle" },
);
throttleSchema.index({ expiresAt: 1 }, { expireAfterSeconds: 0 });

type IThrottle = InferSchemaType<typeof throttleSchema> & { _id: mongoose.Types.ObjectId };
const AdminLoginThrottle: Model<IThrottle> =
  mongoose.models.AdminLoginThrottle ??
  mongoose.model<IThrottle>("AdminLoginThrottle", throttleSchema);

export function adminUsername(): string {
  return (process.env.ADMIN_USERNAME ?? "theboys").trim();
}

export function isAdminDashboardConfigured(): boolean {
  return Boolean(process.env.ADMIN_PASSWORD_HASH);
}

function safeEqual(a: string, b: string): boolean {
  const x = Buffer.from(sha256(a));
  const y = Buffer.from(sha256(b));
  return timingSafeEqual(x, y);
}

/** Env-friendly hash: `.` separators (a `$` would be expanded by dotenv). */
function envHash(): string | null {
  const raw = process.env.ADMIN_PASSWORD_HASH?.trim();
  return raw ? raw.replaceAll(".", "$") : null;
}

export function clientIp(request: Request): string {
  const fwd = request.headers.get("x-forwarded-for");
  return (fwd?.split(",")[0] ?? request.headers.get("x-real-ip") ?? "unknown").trim();
}

export type AdminLoginResult =
  | { ok: true; token: string; expiresAt: Date }
  | { ok: false; reason: "invalid" | "locked" | "unconfigured"; retryMinutes?: number };

export async function adminLogin(
  username: string,
  password: string,
  ip: string,
): Promise<AdminLoginResult> {
  const hash = envHash();
  if (!hash) return { ok: false, reason: "unconfigured" };

  await connectDB();
  const key = `ip:${ip}`;
  const throttle = await AdminLoginThrottle.findOne({ key });
  if (throttle?.lockedUntil && throttle.lockedUntil > new Date()) {
    return {
      ok: false,
      reason: "locked",
      retryMinutes: Math.ceil((throttle.lockedUntil.getTime() - Date.now()) / 60000),
    };
  }

  const userOk = safeEqual(username.trim().toLowerCase(), adminUsername().toLowerCase());
  const passOk = userOk ? await verifySecret(password, hash) : (await burnPasswordCheck(password), false);

  if (!userOk || !passOk) {
    const failures = (throttle?.failures ?? 0) + 1;
    const locked = failures >= MAX_FAILURES;
    await AdminLoginThrottle.updateOne(
      { key },
      {
        $set: {
          failures: locked ? 0 : failures,
          lockedUntil: locked ? new Date(Date.now() + LOCK_MS) : null,
          expiresAt: new Date(Date.now() + 24 * 60 * 60 * 1000),
        },
      },
      { upsert: true },
    );
    return locked
      ? { ok: false, reason: "locked", retryMinutes: LOCK_MS / 60000 }
      : { ok: false, reason: "invalid" };
  }

  await AdminLoginThrottle.deleteOne({ key });
  const token = generateToken();
  const expiresAt = new Date(Date.now() + ADMIN_SESSION_TTL_MS);
  await AdminSession.create({ tokenHash: sha256(token), username: adminUsername(), ip, expiresAt });
  return { ok: true, token, expiresAt };
}

export function adminCookieOptions(token: string, expiresAt: Date) {
  return {
    name: ADMIN_COOKIE,
    value: token,
    httpOnly: true,
    secure: process.env.NODE_ENV === "production",
    sameSite: "strict" as const,
    path: "/",
    expires: expiresAt,
  };
}

export function clearAdminCookieOptions() {
  return { ...adminCookieOptions("", new Date(0)), maxAge: 0 };
}

/** Reads and validates the dashboard session cookie (server components + route handlers). */
export async function getAdminSession(): Promise<{ username: string } | null> {
  const token = (await cookies()).get(ADMIN_COOKIE)?.value;
  if (!token) return null;
  await connectDB();
  const session = await AdminSession.findOne({
    tokenHash: sha256(token),
    expiresAt: { $gt: new Date() },
  }).lean();
  return session ? { username: session.username } : null;
}

export async function destroyAdminSession(): Promise<void> {
  const token = (await cookies()).get(ADMIN_COOKIE)?.value;
  if (!token) return;
  await connectDB();
  await AdminSession.deleteOne({ tokenHash: sha256(token) });
}

/** CSRF guard for cookie-authenticated writes: the Origin must be this site. */
export function isSameOrigin(request: Request): boolean {
  if (request.method === "GET" || request.method === "HEAD") return true;
  const origin = request.headers.get("origin");
  if (!origin) return false;
  let originHost: string;
  try {
    originHost = new URL(origin).host;
  } catch {
    return false;
  }
  const hosts = [
    request.headers.get("x-forwarded-host"),
    request.headers.get("host"),
    new URL(request.url).host,
  ].filter(Boolean);
  return hosts.includes(originHost);
}
