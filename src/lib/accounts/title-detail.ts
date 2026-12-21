import type mongoose from "mongoose";
import { tmdbFetch } from "@/lib/tmdb/client";
import { AccountWatchEvent, AccountWatchlist } from "./models";
import { toLibraryItem } from "./library";
import { toCards, type TmdbListItem } from "./tmdb-map";

interface TmdbDetailRaw {
  id: number;
  title?: string;
  name?: string;
  tagline?: string;
  overview?: string;
  poster_path?: string | null;
  backdrop_path?: string | null;
  release_date?: string;
  first_air_date?: string;
  runtime?: number | null;
  episode_run_time?: number[];
  vote_average?: number;
  vote_count?: number;
  genres?: Array<{ id: number; name: string }>;
  number_of_seasons?: number;
  seasons?: Array<{
    season_number: number;
    name: string;
    episode_count: number;
    poster_path: string | null;
    air_date?: string | null;
  }>;
  videos?: { results: Array<{ key: string; site: string; type: string; official?: boolean }> };
  credits?: {
    cast: Array<{ id: number; name: string; character?: string; profile_path: string | null }>;
    crew: Array<{ name: string; job: string }>;
  };
  similar?: { results: TmdbListItem[] };
  recommendations?: { results: TmdbListItem[] };
}

function pickTrailer(raw: TmdbDetailRaw): string | null {
  const vids = (raw.videos?.results ?? []).filter((v) => v.site === "YouTube");
  const best =
    vids.find((v) => v.type === "Trailer" && v.official) ??
    vids.find((v) => v.type === "Trailer") ??
    vids.find((v) => v.type === "Teaser") ??
    null;
  return best?.key ?? null;
}

export async function buildTitleDetail(
  mediaType: "movie" | "tv",
  tmdbId: number,
  accountId: mongoose.Types.ObjectId,
) {
  const [raw, inList, lastEvent] = await Promise.all([
    tmdbFetch<TmdbDetailRaw>(`/${mediaType}/${tmdbId}`, {
      append_to_response: "videos,credits,similar,recommendations",
    }),
    AccountWatchlist.exists({ accountId, tmdbId, mediaType }),
    AccountWatchEvent.findOne({ accountId, tmdbId, mediaType })
      .sort({ watchedAt: -1 })
      .lean(),
  ]);

  const recs = toCards(raw.recommendations?.results, mediaType);
  const more = recs.length >= 6 ? recs : [...recs, ...toCards(raw.similar?.results, mediaType)];
  const director =
    raw.credits?.crew.find((c) => c.job === "Director")?.name ??
    raw.credits?.crew.find((c) => c.job === "Executive Producer")?.name ??
    null;

  return {
    tmdbId: raw.id,
    mediaType,
    title: raw.title ?? raw.name ?? "Untitled",
    tagline: raw.tagline || null,
    overview: raw.overview ?? "",
    posterPath: raw.poster_path ?? null,
    backdropPath: raw.backdrop_path ?? null,
    releaseDate: raw.release_date || raw.first_air_date || null,
    runtime: raw.runtime ?? raw.episode_run_time?.[0] ?? null,
    voteAverage: Math.round((raw.vote_average ?? 0) * 10) / 10,
    voteCount: raw.vote_count ?? 0,
    genres: (raw.genres ?? []).map((g) => g.name),
    director,
    trailerYoutubeKey: pickTrailer(raw),
    cast: (raw.credits?.cast ?? []).slice(0, 15).map((c) => ({
      id: c.id,
      name: c.name,
      character: c.character ?? null,
      profilePath: c.profile_path,
    })),
    seasons:
      mediaType === "tv"
        ? (raw.seasons ?? [])
            .filter((s) => s.season_number > 0 && s.episode_count > 0)
            .map((s) => ({
              seasonNumber: s.season_number,
              name: s.name,
              episodeCount: s.episode_count,
              posterPath: s.poster_path,
              airDate: s.air_date ?? null,
            }))
        : [],
    numberOfSeasons: raw.number_of_seasons ?? null,
    moreLikeThis: more.filter((c) => c.tmdbId !== raw.id).slice(0, 18),
    inMyList: Boolean(inList),
    lastWatched: lastEvent ? toLibraryItem(lastEvent) : null,
  };
}
