import { withErrorHandling } from "@/lib/api/route-handler";
import { jsonData, jsonError } from "@/lib/api/response";
import { isTmdbConfigured, tmdbFetchFresh } from "@/lib/tmdb/client";
import type { TmdbPagedResults } from "@/lib/tmdb/types";
import { requireAccount } from "@/lib/accounts/auth";
import { toCards, type TmdbListItem } from "@/lib/accounts/tmdb-map";

export async function GET(request: Request) {
  const auth = await requireAccount(request);
  if (!auth.ok) return auth.response;

  return withErrorHandling(async () => {
    if (!isTmdbConfigured()) {
      return jsonError("TMDB is not configured", 503, "TMDB_NOT_CONFIGURED");
    }
    const sp = new URL(request.url).searchParams;
    const q = sp.get("q")?.trim() ?? "";
    const type = sp.get("type");
    const page = Math.min(Math.max(Number(sp.get("page") ?? 1) || 1, 1), 20);
    if (q.length < 2) {
      return jsonError("Type at least 2 characters", 400, "VALIDATION_ERROR");
    }

    const mediaType = type === "movie" || type === "tv" ? type : undefined;
    const path = mediaType ? `/search/${mediaType}` : "/search/multi";
    const data = await tmdbFetchFresh<TmdbPagedResults<TmdbListItem>>(path, {
      query: q.slice(0, 100),
      page,
      include_adult: "false",
    });

    return jsonData({
      items: toCards(data.results, mediaType),
      page,
      totalPages: data.total_pages,
    });
  });
}
