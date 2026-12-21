import { withErrorHandling } from "@/lib/api/route-handler";
import { jsonData, jsonError } from "@/lib/api/response";
import { requireAccount } from "@/lib/accounts/auth";
import { AccountWatchlist } from "@/lib/accounts/models";

/** DELETE /watchlist/:tmdbId?mediaType=movie|tv */
export async function DELETE(
  request: Request,
  { params }: { params: Promise<{ tmdbId: string }> },
) {
  const auth = await requireAccount(request);
  if (!auth.ok) return auth.response;
  return withErrorHandling(async () => {
    const tmdbId = Number((await params).tmdbId);
    const mediaType = new URL(request.url).searchParams.get("mediaType");
    if (!Number.isInteger(tmdbId) || (mediaType !== "movie" && mediaType !== "tv")) {
      return jsonError("Invalid title", 400, "VALIDATION_ERROR");
    }
    await AccountWatchlist.deleteOne({ accountId: auth.account._id, tmdbId, mediaType });
    return jsonData({ inMyList: false });
  });
}
