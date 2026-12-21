import { z } from "zod";
import { withErrorHandling } from "@/lib/api/route-handler";
import { jsonData, jsonError, parseJsonBody } from "@/lib/api/response";
import { requireAccount, serializeAccount } from "@/lib/accounts/auth";

export async function GET(request: Request) {
  // Allowed while PIN-locked so the app can tell whether to show the PIN pad.
  const auth = await requireAccount(request, { allowPinLocked: true });
  if (!auth.ok) return auth.response;
  return jsonData({ account: serializeAccount(auth.account, auth.session) });
}

const patchSchema = z.object({
  displayName: z.string().trim().min(2).max(32).optional(),
  avatarColor: z
    .string()
    .regex(/^#[0-9a-fA-F]{6}$/)
    .optional(),
});

export async function PATCH(request: Request) {
  const auth = await requireAccount(request);
  if (!auth.ok) return auth.response;
  const body = await parseJsonBody<unknown>(request);
  if (body instanceof Response) return body;

  return withErrorHandling(async () => {
    const parsed = patchSchema.safeParse(body);
    if (!parsed.success) {
      return jsonError("Invalid profile details", 400, "VALIDATION_ERROR");
    }
    if (parsed.data.displayName) auth.account.displayName = parsed.data.displayName;
    if (parsed.data.avatarColor) auth.account.avatarColor = parsed.data.avatarColor;
    await auth.account.save();
    return jsonData({ account: serializeAccount(auth.account, auth.session) });
  });
}
