import { z } from "zod";
import { withErrorHandling } from "@/lib/api/route-handler";
import { jsonData, jsonError, parseJsonBody } from "@/lib/api/response";
import { verifyPin } from "@/lib/accounts/crypto";
import {
  MAX_PIN_FAILURES,
  requireAccount,
  serializeAccount,
} from "@/lib/accounts/auth";

const schema = z.object({ pin: z.string().regex(/^\d{4,6}$/) });

/** Unlocks this session. After 5 wrong PINs the session is destroyed. */
export async function POST(request: Request) {
  const auth = await requireAccount(request, { allowPinLocked: true });
  if (!auth.ok) return auth.response;
  const body = await parseJsonBody<unknown>(request);
  if (body instanceof Response) return body;

  return withErrorHandling(async () => {
    const { account, session } = auth;
    if (!account.pinHash) {
      return jsonData({ account: serializeAccount(account, session) });
    }

    const parsed = schema.safeParse(body);
    const ok = parsed.success && (await verifyPin(parsed.data.pin, account.pinHash));

    if (!ok) {
      session.pinFailures = (session.pinFailures ?? 0) + 1;
      if (session.pinFailures >= MAX_PIN_FAILURES) {
        await session.deleteOne();
        return jsonError(
          "Too many wrong PINs. Sign in again with your password.",
          401,
          "PIN_LOCKED_OUT",
        );
      }
      await session.save();
      return jsonError(
        `Wrong PIN. ${MAX_PIN_FAILURES - session.pinFailures} attempts left.`,
        401,
        "INVALID_PIN",
      );
    }

    session.pinVerified = true;
    session.pinFailures = 0;
    await session.save();
    return jsonData({ account: serializeAccount(account, session) });
  });
}
