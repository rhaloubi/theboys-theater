import mongoose from "mongoose";
import { z } from "zod";
import { withErrorHandling } from "@/lib/api/route-handler";
import { jsonData, jsonError, parseJsonBody } from "@/lib/api/response";
import { WATCH_DEDUPE_MS } from "@/lib/constants/profiles";
import { requireAccount } from "@/lib/accounts/auth";
import { AccountWatchEvent } from "@/lib/accounts/models";
import { toLibraryItem } from "@/lib/accounts/library";

/** This account's own watch history. There is no way to query anyone else's. */
export async function GET(request: Request) {
  const auth = await requireAccount(request);
  if (!auth.ok) return auth.response;
  return withErrorHandling(async () => {
    const sp = new URL(request.url).searchParams;
    const limit = Math.min(Math.max(Number(sp.get("limit") ?? 30) || 30, 1), 100);
    const cursor = sp.get("cursor");

    const filter: Record<string, unknown> = { accountId: auth.account._id };
    if (cursor) {
      if (!mongoose.isValidObjectId(cursor)) return jsonError("Invalid cursor", 400);
      filter._id = { $lt: new mongoose.Types.ObjectId(cursor) };
    }

    const docs = await AccountWatchEvent.find(filter)
      .sort({ _id: -1 })
      .limit(limit + 1)
      .lean();
    const hasMore = docs.length > limit;
    const slice = hasMore ? docs.slice(0, limit) : docs;
    return jsonData({
      items: slice.map(toLibraryItem),
      nextCursor: hasMore ? slice[slice.length - 1]._id.toString() : null,
    });
  });
}

const createSchema = z.object({
  tmdbId: z.number().int().positive(),
  mediaType: z.enum(["movie", "tv"]),
  title: z.string().min(1).max(300),
  posterPath: z.string().max(200).nullable().optional(),
  backdropPath: z.string().max(200).nullable().optional(),
  seasonNumber: z.number().int().min(0).nullable().optional(),
  episodeNumber: z.number().int().min(0).nullable().optional(),
  episodeTitle: z.string().max(300).nullable().optional(),
});

export async function POST(request: Request) {
  const auth = await requireAccount(request);
  if (!auth.ok) return auth.response;
  const body = await parseJsonBody<unknown>(request);
  if (body instanceof Response) return body;

  return withErrorHandling(async () => {
    const parsed = createSchema.safeParse(body);
    if (!parsed.success) return jsonError("Invalid watch event", 400, "VALIDATION_ERROR");
    const d = parsed.data;
    const seasonNumber = d.mediaType === "tv" ? (d.seasonNumber ?? 1) : null;
    const episodeNumber = d.mediaType === "tv" ? (d.episodeNumber ?? 1) : null;

    const existing = await AccountWatchEvent.findOne({
      accountId: auth.account._id,
      tmdbId: d.tmdbId,
      mediaType: d.mediaType,
      seasonNumber,
      episodeNumber,
      watchedAt: { $gte: new Date(Date.now() - WATCH_DEDUPE_MS) },
    });

    if (existing) {
      existing.watchedAt = new Date();
      await existing.save();
      return jsonData({ item: toLibraryItem(existing), deduplicated: true });
    }

    const event = await AccountWatchEvent.create({
      accountId: auth.account._id,
      ...d,
      seasonNumber,
      episodeNumber,
      watchedAt: new Date(),
    });
    return jsonData({ item: toLibraryItem(event), deduplicated: false }, { status: 201 });
  });
}

/** Clears this account's entire history. */
export async function DELETE(request: Request) {
  const auth = await requireAccount(request);
  if (!auth.ok) return auth.response;
  return withErrorHandling(async () => {
    const { deletedCount } = await AccountWatchEvent.deleteMany({ accountId: auth.account._id });
    return jsonData({ deleted: deletedCount });
  });
}
