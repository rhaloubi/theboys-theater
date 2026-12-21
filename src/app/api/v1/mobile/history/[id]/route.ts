import mongoose from "mongoose";
import { z } from "zod";
import { withErrorHandling } from "@/lib/api/route-handler";
import { jsonData, jsonError, parseJsonBody } from "@/lib/api/response";
import { requireAccount } from "@/lib/accounts/auth";
import { AccountWatchEvent } from "@/lib/accounts/models";
import { toLibraryItem } from "@/lib/accounts/library";

type Ctx = { params: Promise<{ id: string }> };

const patchSchema = z.object({
  progressSeconds: z.number().min(0).optional(),
  durationSeconds: z.number().min(0).nullable().optional(),
  completed: z.boolean().optional(),
});

export async function PATCH(request: Request, { params }: Ctx) {
  const auth = await requireAccount(request);
  if (!auth.ok) return auth.response;
  const body = await parseJsonBody<unknown>(request);
  if (body instanceof Response) return body;
  return withErrorHandling(async () => {
    const { id } = await params;
    if (!mongoose.isValidObjectId(id)) return jsonError("Invalid id", 400);
    const parsed = patchSchema.safeParse(body);
    if (!parsed.success) return jsonError("Invalid update", 400, "VALIDATION_ERROR");

    // accountId in the filter: an id from another account simply isn't found.
    const doc = await AccountWatchEvent.findOneAndUpdate(
      { _id: id, accountId: auth.account._id },
      { $set: { ...parsed.data, watchedAt: new Date() } },
      { returnDocument: "after" },
    );
    if (!doc) return jsonError("Not found", 404, "NOT_FOUND");
    return jsonData({ item: toLibraryItem(doc) });
  });
}

export async function DELETE(request: Request, { params }: Ctx) {
  const auth = await requireAccount(request);
  if (!auth.ok) return auth.response;
  return withErrorHandling(async () => {
    const { id } = await params;
    if (!mongoose.isValidObjectId(id)) return jsonError("Invalid id", 400);
    const res = await AccountWatchEvent.deleteOne({ _id: id, accountId: auth.account._id });
    if (!res.deletedCount) return jsonError("Not found", 404, "NOT_FOUND");
    return jsonData({ success: true });
  });
}
