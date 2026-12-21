import mongoose from "mongoose";
import { connectDB } from "@/lib/db/mongodb";
import { AccountWatchEvent, AccountWatchlist } from "./models";

export interface LibraryItem {
  id: string;
  tmdbId: number;
  mediaType: "movie" | "tv";
  title: string;
  posterPath: string | null;
  backdropPath: string | null;
  seasonNumber: number | null;
  episodeNumber: number | null;
  episodeTitle: string | null;
  progressSeconds: number;
  durationSeconds: number | null;
  completed: boolean;
  watchedAt: string;
}

type EventLike = {
  _id: mongoose.Types.ObjectId;
  tmdbId: number;
  mediaType: string;
  title: string;
  posterPath?: string | null;
  backdropPath?: string | null;
  seasonNumber?: number | null;
  episodeNumber?: number | null;
  episodeTitle?: string | null;
  progressSeconds?: number | null;
  durationSeconds?: number | null;
  completed?: boolean | null;
  watchedAt: Date;
};

export function toLibraryItem(e: EventLike): LibraryItem {
  return {
    id: e._id.toString(),
    tmdbId: e.tmdbId,
    mediaType: e.mediaType as "movie" | "tv",
    title: e.title,
    posterPath: e.posterPath ?? null,
    backdropPath: e.backdropPath ?? null,
    seasonNumber: e.seasonNumber ?? null,
    episodeNumber: e.episodeNumber ?? null,
    episodeTitle: e.episodeTitle ?? null,
    progressSeconds: e.progressSeconds ?? 0,
    durationSeconds: e.durationSeconds ?? null,
    completed: e.completed ?? false,
    watchedAt: e.watchedAt.toISOString(),
  };
}

/** Latest event per title (TV keeps the last episode), this account only. */
export async function getContinueWatching(
  accountId: mongoose.Types.ObjectId,
  limit = 20,
): Promise<LibraryItem[]> {
  await connectDB();
  const docs = await AccountWatchEvent.aggregate<EventLike>([
    { $match: { accountId, completed: false } },
    { $sort: { watchedAt: -1 } },
    {
      $group: {
        _id: { tmdbId: "$tmdbId", mediaType: "$mediaType" },
        doc: { $first: "$$ROOT" },
      },
    },
    { $replaceRoot: { newRoot: "$doc" } },
    { $sort: { watchedAt: -1 } },
    { $limit: limit },
  ]);
  return docs.map(toLibraryItem);
}

export interface WatchlistEntry {
  tmdbId: number;
  mediaType: "movie" | "tv";
  title: string;
  posterPath: string | null;
  backdropPath: string | null;
  addedAt: string;
}

export async function getWatchlist(
  accountId: mongoose.Types.ObjectId,
  limit = 200,
): Promise<WatchlistEntry[]> {
  await connectDB();
  const docs = await AccountWatchlist.find({ accountId })
    .sort({ addedAt: -1 })
    .limit(limit)
    .lean();
  return docs.map((d) => ({
    tmdbId: d.tmdbId,
    mediaType: d.mediaType as "movie" | "tv",
    title: d.title,
    posterPath: d.posterPath ?? null,
    backdropPath: d.backdropPath ?? null,
    addedAt: d.addedAt.toISOString(),
  }));
}
