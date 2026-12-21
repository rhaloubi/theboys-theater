import { z } from "zod";
import { withErrorHandling } from "@/lib/api/route-handler";
import { jsonData, jsonError, parseJsonBody } from "@/lib/api/response";
import { hashSecret, verifySecret } from "@/lib/accounts/crypto";
import { AccountSession } from "@/lib/accounts/models";
import { requireAccount } from "@/lib/accounts/auth";

const schema = z.object({
  currentPassword: z.string().min(1),
  newPassword: z.string().min(8, "Password must be at least 8 characters").max(128),
});

/** Changes the password and signs out every other device. */
export async function POST(request: Request) {
  const auth = await requireAccount(request);
  if (!auth.ok) return auth.response;
  const body = await parseJsonBody<unknown>(request);
  if (body instanceof Response) return body;

  return withErrorHandling(async () => {
    const parsed = schema.safeParse(body);
    if (!parsed.success) {
      return jsonError(parsed.error.issues[0]?.message ?? "Invalid password", 400, "VALIDATION_ERROR");
    }
    if (!(await verifySecret(parsed.data.currentPassword, auth.account.passwordHash))) {
      return jsonError("Current password is incorrect.", 401, "INVALID_PASSWORD");
    }
    auth.account.passwordHash = await hashSecret(parsed.data.newPassword);
    await auth.account.save();
    await AccountSession.deleteMany({
      accountId: auth.account._id,
      _id: { $ne: auth.session._id },
    });
    return jsonData({ success: true });
  });
}
