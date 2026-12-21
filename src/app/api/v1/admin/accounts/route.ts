import { withErrorHandling } from "@/lib/api/route-handler";
import { jsonData } from "@/lib/api/response";
import { requireAdmin, serializeAccountForAdmin } from "@/lib/accounts/auth";
import { ACCOUNT_STATUSES, Account } from "@/lib/accounts/models";

/** GET /admin/accounts?status=pending&q=text */
export async function GET(request: Request) {
  const auth = await requireAdmin(request);
  if (!auth.ok) return auth.response;
  return withErrorHandling(async () => {
    const sp = new URL(request.url).searchParams;
    const status = sp.get("status");
    const q = sp.get("q")?.trim();

    const filter: Record<string, unknown> = {};
    if (status && (ACCOUNT_STATUSES as readonly string[]).includes(status)) {
      filter.status = status;
    }
    if (q) {
      const rx = new RegExp(q.replace(/[.*+?^${}()|[\]\\]/g, "\\$&").slice(0, 60), "i");
      filter.$or = [{ email: rx }, { displayName: rx }];
    }

    const accounts = await Account.find(filter).sort({ createdAt: -1 }).limit(500);
    return jsonData({ items: accounts.map(serializeAccountForAdmin) });
  });
}
