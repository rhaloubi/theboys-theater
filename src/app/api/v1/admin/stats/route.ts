import { withErrorHandling } from "@/lib/api/route-handler";
import { jsonData } from "@/lib/api/response";
import { requireAdmin } from "@/lib/accounts/auth";
import { Account, AccountSession } from "@/lib/accounts/models";

export async function GET(request: Request) {
  const auth = await requireAdmin(request);
  if (!auth.ok) return auth.response;
  return withErrorHandling(async () => {
    const [byStatus, activeSessions] = await Promise.all([
      Account.aggregate<{ _id: string; count: number }>([
        { $group: { _id: "$status", count: { $sum: 1 } } },
      ]),
      AccountSession.countDocuments({
        lastSeenAt: { $gte: new Date(Date.now() - 7 * 24 * 60 * 60 * 1000) },
      }),
    ]);
    const counts = { pending: 0, approved: 0, rejected: 0, suspended: 0 };
    for (const row of byStatus) {
      if (row._id in counts) counts[row._id as keyof typeof counts] = row.count;
    }
    return jsonData({ accounts: counts, activeSessionsLast7Days: activeSessions });
  });
}
