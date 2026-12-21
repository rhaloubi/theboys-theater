import mongoose from "mongoose";
import { z } from "zod";
import { withErrorHandling } from "@/lib/api/route-handler";
import { jsonData, jsonError, parseJsonBody } from "@/lib/api/response";
import { requireAdmin, serializeAccountForAdmin } from "@/lib/accounts/auth";
import {
  Account,
  AccountSearch,
  AccountSession,
  AccountWatchEvent,
  AccountWatchlist,
} from "@/lib/accounts/models";

type Ctx = { params: Promise<{ id: string }> };

const schema = z.object({
  action: z.enum([
    "approve",
    "reject",
    "suspend",
    "reactivate",
    "reset-pin",
    "sign-out-all",
    "make-admin",
    "remove-admin",
  ]),
  reason: z.string().trim().max(280).optional(),
});

/**
 * Admin actions on one account. Admins manage access only: this API
 * never returns an account's watch history or searches.
 */
export async function PATCH(request: Request, { params }: Ctx) {
  const auth = await requireAdmin(request);
  if (!auth.ok) return auth.response;
  const body = await parseJsonBody<unknown>(request);
  if (body instanceof Response) return body;

  return withErrorHandling(async () => {
    const { id } = await params;
    if (!mongoose.isValidObjectId(id)) return jsonError("Invalid id", 400);
    const parsed = schema.safeParse(body);
    if (!parsed.success) return jsonError("Unknown action", 400, "VALIDATION_ERROR");

    const account = await Account.findById(id);
    if (!account) return jsonError("Account not found", 404, "NOT_FOUND");

    const isSelf = auth.actor.accountId ? account._id.equals(auth.actor.accountId) : false;
    const { action, reason } = parsed.data;
    if (isSelf && ["reject", "suspend", "remove-admin"].includes(action)) {
      return jsonError("You can't do that to your own account.", 400, "SELF_ACTION");
    }

    const review = (status: "approved" | "rejected" | "suspended") => {
      account.status = status;
      account.reviewedAt = new Date();
      account.reviewedBy = auth.actor.label;
      account.reviewReason = reason ?? null;
    };

    switch (action) {
      case "approve":
      case "reactivate":
        review("approved");
        break;
      case "reject":
        review("rejected");
        await AccountSession.deleteMany({ accountId: account._id });
        break;
      case "suspend":
        review("suspended");
        await AccountSession.deleteMany({ accountId: account._id });
        break;
      case "reset-pin":
        account.pinHash = null;
        await AccountSession.updateMany({ accountId: account._id }, { pinVerified: true, pinFailures: 0 });
        break;
      case "sign-out-all":
        await AccountSession.deleteMany({ accountId: account._id });
        break;
      case "make-admin":
        account.role = "admin";
        break;
      case "remove-admin":
        account.role = "user";
        break;
    }
    await account.save();
    return jsonData({ account: serializeAccountForAdmin(account) });
  });
}

/** Permanently deletes the account and all of its private data. */
export async function DELETE(request: Request, { params }: Ctx) {
  const auth = await requireAdmin(request);
  if (!auth.ok) return auth.response;
  return withErrorHandling(async () => {
    const { id } = await params;
    if (!mongoose.isValidObjectId(id)) return jsonError("Invalid id", 400);
    if (auth.actor.accountId?.equals(id)) {
      return jsonError("You can't delete your own account.", 400, "SELF_ACTION");
    }
    const accountId = new mongoose.Types.ObjectId(id);
    const res = await Account.deleteOne({ _id: accountId });
    if (!res.deletedCount) return jsonError("Account not found", 404, "NOT_FOUND");
    await Promise.all([
      AccountSession.deleteMany({ accountId }),
      AccountWatchEvent.deleteMany({ accountId }),
      AccountWatchlist.deleteMany({ accountId }),
      AccountSearch.deleteMany({ accountId }),
    ]);
    return jsonData({ success: true });
  });
}
