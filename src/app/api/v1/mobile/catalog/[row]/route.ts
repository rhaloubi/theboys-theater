import { withErrorHandling } from "@/lib/api/route-handler";
import { jsonData, jsonError } from "@/lib/api/response";
import { isTmdbConfigured, tmdbFetch } from "@/lib/tmdb/client";
import type { TmdbPagedResults } from "@/lib/tmdb/types";
import { requireAccount } from "@/lib/accounts/auth";
import { findCatalogRow, toCards, type TmdbListItem } from "@/lib/accounts/tmdb-map";

export async function GET(
  request: Request,
  { params }: { params: Promise<{ row: string }> },
) {
  const auth = await requireAccount(request);
  if (!auth.ok) return auth.response;

  return withErrorHandling(async () => {
    if (!isTmdbConfigured()) {
      return jsonError("TMDB is not configured", 503, "TMDB_NOT_CONFIGURED");
    }
    const { row: rowId } = await params;
    const row = findCatalogRow(rowId);
    if (!row) return jsonError("Unknown row", 404, "NOT_FOUND");

    const page = Math.min(Math.max(Number(new URL(request.url).searchParams.get("page") ?? 1) || 1, 1), 50);
    const data = await tmdbFetch<TmdbPagedResults<TmdbListItem>>(row.path, {
      ...(row.params ?? {}),
      page,
    });
    return jsonData({
      id: row.id,
      title: row.title,
      items: toCards(data.results, row.mediaType),
      page,
      totalPages: Math.min(data.total_pages, 50),
    });
  });
}
