import { withErrorHandling } from "@/lib/api/route-handler";
import { jsonData, jsonError } from "@/lib/api/response";
import { isTmdbConfigured } from "@/lib/tmdb/client";
import { requireAccount } from "@/lib/accounts/auth";
import { buildTitleDetail } from "@/lib/accounts/title-detail";

export async function GET(
  request: Request,
  { params }: { params: Promise<{ id: string }> },
) {
  const auth = await requireAccount(request);
  if (!auth.ok) return auth.response;
  return withErrorHandling(async () => {
    if (!isTmdbConfigured()) return jsonError("TMDB is not configured", 503, "TMDB_NOT_CONFIGURED");
    const tmdbId = Number((await params).id);
    if (!Number.isInteger(tmdbId) || tmdbId <= 0) return jsonError("Invalid id", 400);
    try {
      return jsonData({ title: await buildTitleDetail("movie", tmdbId, auth.account._id) });
    } catch {
      return jsonError("Title not found", 404, "NOT_FOUND");
    }
  });
}
