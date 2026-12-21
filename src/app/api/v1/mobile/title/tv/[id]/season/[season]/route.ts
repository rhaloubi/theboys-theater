import { withErrorHandling } from "@/lib/api/route-handler";
import { jsonData, jsonError } from "@/lib/api/response";
import { isTmdbConfigured, tmdbFetch } from "@/lib/tmdb/client";
import { requireAccount } from "@/lib/accounts/auth";
import { AccountWatchEvent } from "@/lib/accounts/models";

interface SeasonRaw {
  season_number: number;
  name: string;
  overview?: string;
  episodes: Array<{
    episode_number: number;
    name: string;
    overview?: string;
    still_path: string | null;
    runtime: number | null;
    air_date?: string | null;
    vote_average?: number;
  }>;
}

export async function GET(
  request: Request,
  { params }: { params: Promise<{ id: string; season: string }> },
) {
  const auth = await requireAccount(request);
  if (!auth.ok) return auth.response;
  return withErrorHandling(async () => {
    if (!isTmdbConfigured()) return jsonError("TMDB is not configured", 503, "TMDB_NOT_CONFIGURED");
    const { id, season } = await params;
    const tmdbId = Number(id);
    const seasonNumber = Number(season);
    if (!Number.isInteger(tmdbId) || !Number.isInteger(seasonNumber)) {
      return jsonError("Invalid id or season", 400);
    }

    const [raw, watched] = await Promise.all([
      tmdbFetch<SeasonRaw>(`/tv/${tmdbId}/season/${seasonNumber}`),
      AccountWatchEvent.distinct("episodeNumber", {
        accountId: auth.account._id,
        tmdbId,
        mediaType: "tv",
        seasonNumber,
      }),
    ]);
    const watchedSet = new Set(watched);

    return jsonData({
      seasonNumber: raw.season_number,
      name: raw.name,
      overview: raw.overview ?? "",
      episodes: raw.episodes.map((e) => ({
        episodeNumber: e.episode_number,
        name: e.name,
        overview: e.overview ?? "",
        stillPath: e.still_path,
        runtime: e.runtime,
        airDate: e.air_date ?? null,
        voteAverage: Math.round((e.vote_average ?? 0) * 10) / 10,
        watched: watchedSet.has(e.episode_number),
      })),
    });
  });
}
