import type mongoose from "mongoose";
import type { HydratedDocument } from "mongoose";
import { getAdminSession, isSameOrigin } from "./admin-dashboard";
import { NextResponse } from "next/server";
import { jsonError } from "@/lib/api/response";
import { handleRouteError } from "@/lib/api/route-handler";
import { connectDB } from "@/lib/db/mongodb";
import { generateToken, sha256 } from "./crypto";
import {
  Account,
  AccountSession,
  type IAccount,
  type IAccountSession,
} from "./models";

export const ACCOUNT_SESSION_TTL_MS = 60 * 24 * 60 * 60 * 1000; // 60 days
export const MAX_PIN_FAILURES = 5;
export const MAX_LOGIN_FAILURES = 8;
export const LOGIN_LOCK_MS = 15 * 60 * 1000;

type AccountDoc = HydratedDocument<IAccount>;
type SessionDoc = HydratedDocument<IAccountSession>;

export type AuthOk = {
  ok: true;
  account: AccountDoc;
  session: SessionDoc;
};
export type AuthFail = { ok: false; response: NextResponse };

export function readBearer(request: Request): string | null {
  const header = request.headers.get("authorization") ?? "";
  const match = /^Bearer\s+(.+)$/i.exec(header.trim());
  return match ? match[1].trim() : null;
}

export async function createAccountSession(
  account: Pick<IAccount, "_id" | "pinHash">,
  meta: { deviceName?: string | null; platform?: string | null },
): Promise<string> {
  const token = generateToken();
  await AccountSession.create({
    tokenHash: sha256(token),
    accountId: account._id,
    deviceName: meta.deviceName?.slice(0, 80) ?? null,
    platform: meta.platform?.slice(0, 20) ?? null,
    // A new device must enter the PIN before it can read anything.
    pinVerified: !account.pinHash,
    expiresAt: new Date(Date.now() + ACCOUNT_SESSION_TTL_MS),
  });
  return token;
}

const STATUS_ERRORS: Record<string, [string, string]> = {
  pending: ["Your access request is still waiting for approval.", "ACCOUNT_PENDING"],
  rejected: ["Your access request was declined.", "ACCOUNT_REJECTED"],
  suspended: ["This account has been suspended.", "ACCOUNT_SUSPENDED"],
};

export function statusError(status: string): NextResponse {
  const [message, code] = STATUS_ERRORS[status] ?? [
    "Account not available",
    "ACCOUNT_UNAVAILABLE",
  ];
  return jsonError(message, 403, code);
}

/**
 * Resolves the account behind `Authorization: Bearer <token>`.
 * Every mobile route goes through this, and every query below it is
 * scoped to `account._id`, so nobody can read another account's data.
 */
export async function requireAccount(
  request: Request,
  opts: { allowPinLocked?: boolean } = {},
): Promise<AuthOk | AuthFail> {
  try {
    const token = readBearer(request);
    if (!token) {
      return { ok: false, response: jsonError("Sign in required", 401, "UNAUTHORIZED") };
    }

    await connectDB();
    const session = await AccountSession.findOne({
      tokenHash: sha256(token),
      expiresAt: { $gt: new Date() },
    });
    if (!session) {
      return { ok: false, response: jsonError("Session expired", 401, "UNAUTHORIZED") };
    }

    const account = await Account.findById(session.accountId);
    if (!account) {
      await session.deleteOne();
      return { ok: false, response: jsonError("Session expired", 401, "UNAUTHORIZED") };
    }

    if (account.status !== "approved") {
      // Access was revoked after this session was created.
      await AccountSession.deleteMany({ accountId: account._id });
      return { ok: false, response: statusError(account.status) };
    }

    if (account.pinHash && !session.pinVerified && !opts.allowPinLocked) {
      return {
        ok: false,
        response: jsonError("Enter your PIN to continue", 423, "PIN_REQUIRED"),
      };
    }

    // Touch at most once a minute.
    if (Date.now() - (session.lastSeenAt?.getTime() ?? 0) > 60_000) {
      session.lastSeenAt = new Date();
      await session.save();
    }

    return { ok: true, account, session };
  } catch (err) {
    return { ok: false, response: handleRouteError(err) };
  }
}

export type AdminActor = {
  /** Shown in "reviewed by". */
  label: string;
  /** Set when the admin is a mobile account (bearer token), null for the web dashboard. */
  accountId: mongoose.Types.ObjectId | null;
};

/**
 * Admin API guard. Accepts either the web dashboard session cookie
 * (same-origin writes only) or a bearer token of an account with role=admin.
 */
export async function requireAdmin(
  request: Request,
): Promise<{ ok: true; actor: AdminActor } | AuthFail> {
  try {
    if (!readBearer(request)) {
      const session = await getAdminSession();
      if (!session) {
        return { ok: false, response: jsonError("Admin sign-in required", 401, "UNAUTHORIZED") };
      }
      if (!isSameOrigin(request)) {
        return { ok: false, response: jsonError("Cross-site request blocked", 403, "BAD_ORIGIN") };
      }
      return { ok: true, actor: { label: `dashboard:${session.username}`, accountId: null } };
    }
  } catch (err) {
    return { ok: false, response: handleRouteError(err) };
  }

  const auth = await requireAccount(request);
  if (!auth.ok) return auth;
  if (auth.account.role !== "admin") {
    return { ok: false, response: jsonError("Admins only", 403, "FORBIDDEN") };
  }
  return { ok: true, actor: { label: auth.account.email, accountId: auth.account._id } };
}

export function serializeAccount(
  account: IAccount,
  session?: Pick<IAccountSession, "pinVerified"> | null,
) {
  return {
    id: account._id.toString(),
    email: account.email,
    displayName: account.displayName,
    avatarColor: account.avatarColor ?? "#e50914",
    role: account.role ?? "user",
    status: account.status,
    hasPin: Boolean(account.pinHash),
    pinVerified: session ? Boolean(session.pinVerified) : undefined,
    createdAt: account.createdAt?.toISOString?.() ?? null,
  };
}

export function serializeAccountForAdmin(account: IAccount) {
  return {
    id: account._id.toString(),
    email: account.email,
    displayName: account.displayName,
    avatarColor: account.avatarColor ?? "#e50914",
    role: account.role ?? "user",
    status: account.status,
    hasPin: Boolean(account.pinHash),
    requestNote: account.requestNote ?? null,
    reviewedAt: account.reviewedAt?.toISOString() ?? null,
    reviewedBy: account.reviewedBy ?? null,
    reviewReason: account.reviewReason ?? null,
    lastLoginAt: account.lastLoginAt?.toISOString() ?? null,
    createdAt: account.createdAt?.toISOString?.() ?? null,
  };
}
