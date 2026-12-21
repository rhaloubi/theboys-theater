import { withErrorHandling } from "@/lib/api/route-handler";
import { jsonData, jsonError } from "@/lib/api/response";
import { isTmdbConfigured, tmdbFetch } from "@/lib/tmdb/client";
import type { TmdbPagedResults } from "@/lib/tmdb/types";
import { requireAccount } from "@/lib/accounts/auth";
import { getContinueWatching, getWatchlist } from "@/lib/accounts/library";
import { CATALOG_ROWS, toCards, type TmdbListItem } from "@/lib/accounts/tmdb-map";

export async function GET(request: Request) {
  const auth = await requireAccount(request);
  if (!auth.ok) return auth.response;

  return withErrorHandling(async () => {
    if (!isTmdbConfigured()) {
      return jsonError("TMDB is not configured", 503, "TMDB_NOT_CONFIGURED");
    }

    const accountId = auth.account._id;
    const [hero, continueWatching, myList, ...rows] = await Promise.all([
      tmdbFetch<TmdbPagedResults<TmdbListItem>>("/trending/all/day")
        .then((d) => toCards(d.results).filter((c) => c.backdropPath).slice(0, 8))
        .catch(() => []),
      getContinueWatching(accountId, 15),
      getWatchlist(accountId, 30),
      ...CATALOG_ROWS.map((row) =>
        tmdbFetch<TmdbPagedResults<TmdbListItem>>(row.path, row.params ?? {})
          .then((d) => ({
            id: row.id,
            title: row.title,
            items: toCards(d.results, row.mediaType),
          }))
          .catch(() => ({ id: row.id, title: row.title, items: [] })),
      ),
    ]);

    return jsonData({
      hero,
      continueWatching,
      myList,
      rows: rows.filter((r) => r.items.length > 0),
    });
  });
}
