import { z } from "zod";
import { withErrorHandling } from "@/lib/api/route-handler";
import { jsonData, jsonError, parseJsonBody } from "@/lib/api/response";
import { hashPin, verifySecret } from "@/lib/accounts/crypto";
import { AccountSession } from "@/lib/accounts/models";
import { requireAccount, serializeAccount } from "@/lib/accounts/auth";

const pinField = z.string().regex(/^\d{4,6}$/, "PIN must be 4 to 6 digits");

const setSchema = z.object({ pin: pinField, password: z.string().min(1) });
const removeSchema = z.object({ password: z.string().min(1) });

/** Set or change the PIN. Requires the account password. */
export async function POST(request: Request) {
  const auth = await requireAccount(request);
  if (!auth.ok) return auth.response;
  const body = await parseJsonBody<unknown>(request);
  if (body instanceof Response) return body;

  return withErrorHandling(async () => {
    const parsed = setSchema.safeParse(body);
    if (!parsed.success) {
      return jsonError(
        parsed.error.issues[0]?.message ?? "Invalid PIN",
        400,
        "VALIDATION_ERROR",
      );
    }
    if (!(await verifySecret(parsed.data.password, auth.account.passwordHash))) {
      return jsonError("Password is incorrect.", 401, "INVALID_PASSWORD");
    }

    auth.account.pinHash = await hashPin(parsed.data.pin);
    await auth.account.save();

    // Every other device must now enter the PIN; this one stays unlocked.
    await AccountSession.updateMany(
      { accountId: auth.account._id, _id: { $ne: auth.session._id } },
      { pinVerified: false, pinFailures: 0 },
    );
    auth.session.pinVerified = true;
    auth.session.pinFailures = 0;
    await auth.session.save();

    return jsonData({ account: serializeAccount(auth.account, auth.session) });
  });
}

/** Remove the PIN. Requires the account password. */
export async function DELETE(request: Request) {
  const auth = await requireAccount(request);
  if (!auth.ok) return auth.response;
  const body = await parseJsonBody<unknown>(request);
  if (body instanceof Response) return body;

  return withErrorHandling(async () => {
    const parsed = removeSchema.safeParse(body);
    if (!parsed.success) {
      return jsonError("Password is required", 400, "VALIDATION_ERROR");
    }
    if (!(await verifySecret(parsed.data.password, auth.account.passwordHash))) {
      return jsonError("Password is incorrect.", 401, "INVALID_PASSWORD");
    }
    auth.account.pinHash = null;
    await auth.account.save();
    await AccountSession.updateMany(
      { accountId: auth.account._id },
      { pinVerified: true, pinFailures: 0 },
    );
    auth.session.pinVerified = true;
    return jsonData({ account: serializeAccount(auth.account, auth.session) });
  });
}
