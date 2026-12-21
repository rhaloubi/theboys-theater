import { withErrorHandling } from "@/lib/api/route-handler";
import { jsonData } from "@/lib/api/response";
import { requireAccount } from "@/lib/accounts/auth";

/** The app calls this when it goes to the background, so the PIN is enforced server-side. */
export async function POST(request: Request) {
  const auth = await requireAccount(request, { allowPinLocked: true });
  if (!auth.ok) return auth.response;
  return withErrorHandling(async () => {
    if (auth.account.pinHash && auth.session.pinVerified) {
      auth.session.pinVerified = false;
      await auth.session.save();
    }
    return jsonData({ locked: Boolean(auth.account.pinHash) });
  });
}
