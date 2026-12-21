import { z } from "zod";
import { withErrorHandling } from "@/lib/api/route-handler";
import { jsonData, jsonError, parseJsonBody } from "@/lib/api/response";
import { connectDB } from "@/lib/db/mongodb";
import { burnPasswordCheck, verifySecret } from "@/lib/accounts/crypto";
import { Account } from "@/lib/accounts/models";
import {
  LOGIN_LOCK_MS,
  MAX_LOGIN_FAILURES,
  createAccountSession,
  serializeAccount,
  statusError,
} from "@/lib/accounts/auth";

const schema = z.object({
  email: z.string().trim().min(3).max(160),
  password: z.string().min(1).max(128),
  deviceName: z.string().max(80).optional(),
  platform: z.string().max(20).optional(),
});

const INVALID = () =>
  jsonError("Email or password is incorrect.", 401, "INVALID_CREDENTIALS");

export async function POST(request: Request) {
  const body = await parseJsonBody<unknown>(request);
  if (body instanceof Response) return body;

  return withErrorHandling(async () => {
    const parsed = schema.safeParse(body);
    if (!parsed.success) return INVALID();

    await connectDB();
    const account = await Account.findOne({
      email: parsed.data.email.toLowerCase(),
    });

    if (!account) {
      await burnPasswordCheck(parsed.data.password);
      return INVALID();
    }

    if (account.lockedUntil && account.lockedUntil > new Date()) {
      const minutes = Math.ceil(
        (account.lockedUntil.getTime() - Date.now()) / 60000,
      );
      return jsonError(
        `Too many attempts. Try again in ${minutes} min.`,
        429,
        "LOGIN_LOCKED",
      );
    }

    const ok = await verifySecret(parsed.data.password, account.passwordHash);
    if (!ok) {
      account.failedLoginCount = (account.failedLoginCount ?? 0) + 1;
      if (account.failedLoginCount >= MAX_LOGIN_FAILURES) {
        account.lockedUntil = new Date(Date.now() + LOGIN_LOCK_MS);
        account.failedLoginCount = 0;
      }
      await account.save();
      return INVALID();
    }

    account.failedLoginCount = 0;
    account.lockedUntil = null;

    // Only reveal the review status once the password is proven.
    if (account.status !== "approved") {
      await account.save();
      return statusError(account.status);
    }

    account.lastLoginAt = new Date();
    await account.save();

    const token = await createAccountSession(account, {
      deviceName: parsed.data.deviceName,
      platform: parsed.data.platform,
    });

    return jsonData({
      token,
      account: serializeAccount(account, { pinVerified: !account.pinHash }),
    });
  });
}
