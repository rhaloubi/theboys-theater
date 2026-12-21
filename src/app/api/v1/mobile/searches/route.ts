import { z } from "zod";
import { withErrorHandling } from "@/lib/api/route-handler";
import { jsonData, jsonError, parseJsonBody } from "@/lib/api/response";
import { requireAccount } from "@/lib/accounts/auth";
import { AccountSearch } from "@/lib/accounts/models";

/** Private recent searches: only the signed-in account can read its own. */
export async function GET(request: Request) {
  const auth = await requireAccount(request);
  if (!auth.ok) return auth.response;
  return withErrorHandling(async () => {
    const docs = await AccountSearch.find({ accountId: auth.account._id })
      .sort({ searchedAt: -1 })
      .limit(15)
      .lean();
    return jsonData({
      items: docs.map((d) => ({
        id: d._id.toString(),
        query: d.query,
        searchedAt: d.searchedAt.toISOString(),
      })),
    });
  });
}

const postSchema = z.object({ query: z.string().trim().min(2).max(100) });

export async function POST(request: Request) {
  const auth = await requireAccount(request);
  if (!auth.ok) return auth.response;
  const body = await parseJsonBody<unknown>(request);
  if (body instanceof Response) return body;
  return withErrorHandling(async () => {
    const parsed = postSchema.safeParse(body);
    if (!parsed.success) return jsonError("Invalid query", 400, "VALIDATION_ERROR");
    await AccountSearch.updateOne(
      { accountId: auth.account._id, query: parsed.data.query.toLowerCase() },
      { $set: { searchedAt: new Date() } },
      { upsert: true },
    );
    return jsonData({ success: true });
  });
}

/** DELETE ?id=<id> removes one entry; without id clears all. */
export async function DELETE(request: Request) {
  const auth = await requireAccount(request);
  if (!auth.ok) return auth.response;
  return withErrorHandling(async () => {
    const id = new URL(request.url).searchParams.get("id");
    const filter: Record<string, unknown> = { accountId: auth.account._id };
    if (id) {
      if (!/^[a-f0-9]{24}$/i.test(id)) return jsonError("Invalid id", 400);
      filter._id = id;
    }
    await AccountSearch.deleteMany(filter);
    return jsonData({ success: true });
  });
}
