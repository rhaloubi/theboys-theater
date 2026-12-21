import { z } from "zod";
import { withErrorHandling } from "@/lib/api/route-handler";
import { jsonData, jsonError, parseJsonBody } from "@/lib/api/response";
import { requireAccount } from "@/lib/accounts/auth";
import { AccountWatchlist } from "@/lib/accounts/models";
import { getWatchlist } from "@/lib/accounts/library";

export async function GET(request: Request) {
  const auth = await requireAccount(request);
  if (!auth.ok) return auth.response;
  return withErrorHandling(async () =>
    jsonData({ items: await getWatchlist(auth.account._id) }),
  );
}

const schema = z.object({
  tmdbId: z.number().int().positive(),
  mediaType: z.enum(["movie", "tv"]),
  title: z.string().min(1).max(300),
  posterPath: z.string().max(200).nullable().optional(),
  backdropPath: z.string().max(200).nullable().optional(),
});

export async function POST(request: Request) {
  const auth = await requireAccount(request);
  if (!auth.ok) return auth.response;
  const body = await parseJsonBody<unknown>(request);
  if (body instanceof Response) return body;
  return withErrorHandling(async () => {
    const parsed = schema.safeParse(body);
    if (!parsed.success) return jsonError("Invalid title", 400, "VALIDATION_ERROR");
    const d = parsed.data;
    await AccountWatchlist.updateOne(
      { accountId: auth.account._id, tmdbId: d.tmdbId, mediaType: d.mediaType },
      {
        $set: { title: d.title, posterPath: d.posterPath ?? null, backdropPath: d.backdropPath ?? null },
        $setOnInsert: { addedAt: new Date() },
      },
      { upsert: true },
    );
    return jsonData({ inMyList: true });
  });
}
