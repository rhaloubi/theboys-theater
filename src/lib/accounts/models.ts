import mongoose, { Schema, type InferSchemaType, type Model } from "mongoose";

/**
 * Mobile-app accounts. Deliberately separate from the website's shared
 * `users` profiles so that accounts stay private: nothing in here is
 * exposed by the community / profile-picker routes of the website.
 */

export const ACCOUNT_STATUSES = [
  "pending",
  "approved",
  "rejected",
  "suspended",
] as const;
export type AccountStatus = (typeof ACCOUNT_STATUSES)[number];
export type AccountRole = "user" | "admin";

const accountSchema = new Schema(
  {
    email: {
      type: String,
      required: true,
      unique: true,
      trim: true,
      lowercase: true,
    },
    displayName: { type: String, required: true, trim: true },
    passwordHash: { type: String, required: true },
    status: {
      type: String,
      enum: ACCOUNT_STATUSES,
      default: "pending",
      index: true,
    },
    role: { type: String, enum: ["user", "admin"], default: "user" },
    avatarColor: { type: String, default: "#e50914" },

    /** Optional 4–6 digit PIN that locks the account on every device. */
    pinHash: { type: String, default: null },

    /** Short note the person writes when requesting access. */
    requestNote: { type: String, default: null },
    reviewedAt: { type: Date, default: null },
    reviewedBy: { type: String, default: null },
    reviewReason: { type: String, default: null },

    lastLoginAt: { type: Date, default: null },
    failedLoginCount: { type: Number, default: 0 },
    lockedUntil: { type: Date, default: null },
  },
  { timestamps: true, collection: "accounts" },
);

accountSchema.index({ createdAt: -1 });

export type IAccount = InferSchemaType<typeof accountSchema> & {
  _id: mongoose.Types.ObjectId;
};

export const Account: Model<IAccount> =
  mongoose.models.Account ??
  mongoose.model<IAccount>("Account", accountSchema);

const accountSessionSchema = new Schema(
  {
    tokenHash: { type: String, required: true, unique: true },
    accountId: {
      type: Schema.Types.ObjectId,
      ref: "Account",
      required: true,
      index: true,
    },
    deviceName: { type: String, default: null },
    platform: { type: String, default: null },
    /** False until the PIN is entered on this session (if the account has one). */
    pinVerified: { type: Boolean, default: false },
    pinFailures: { type: Number, default: 0 },
    lastSeenAt: { type: Date, default: Date.now },
    expiresAt: { type: Date, required: true },
  },
  {
    timestamps: { createdAt: true, updatedAt: false },
    collection: "account_sessions",
  },
);

accountSessionSchema.index({ expiresAt: 1 }, { expireAfterSeconds: 0 });

export type IAccountSession = InferSchemaType<typeof accountSessionSchema> & {
  _id: mongoose.Types.ObjectId;
};

export const AccountSession: Model<IAccountSession> =
  mongoose.models.AccountSession ??
  mongoose.model<IAccountSession>("AccountSession", accountSessionSchema);

const accountWatchEventSchema = new Schema(
  {
    accountId: { type: Schema.Types.ObjectId, ref: "Account", required: true },
    tmdbId: { type: Number, required: true },
    mediaType: { type: String, enum: ["movie", "tv"], required: true },
    title: { type: String, required: true },
    posterPath: { type: String, default: null },
    backdropPath: { type: String, default: null },
    seasonNumber: { type: Number, default: null },
    episodeNumber: { type: Number, default: null },
    episodeTitle: { type: String, default: null },
    progressSeconds: { type: Number, default: 0 },
    durationSeconds: { type: Number, default: null },
    completed: { type: Boolean, default: false },
    watchedAt: { type: Date, default: Date.now },
  },
  {
    timestamps: { createdAt: true, updatedAt: false },
    collection: "account_history",
  },
);

accountWatchEventSchema.index({ accountId: 1, watchedAt: -1 });
accountWatchEventSchema.index({ accountId: 1, tmdbId: 1, mediaType: 1 });

export type IAccountWatchEvent = InferSchemaType<
  typeof accountWatchEventSchema
> & { _id: mongoose.Types.ObjectId };

export const AccountWatchEvent: Model<IAccountWatchEvent> =
  mongoose.models.AccountWatchEvent ??
  mongoose.model<IAccountWatchEvent>(
    "AccountWatchEvent",
    accountWatchEventSchema,
  );

const accountWatchlistSchema = new Schema(
  {
    accountId: { type: Schema.Types.ObjectId, ref: "Account", required: true },
    tmdbId: { type: Number, required: true },
    mediaType: { type: String, enum: ["movie", "tv"], required: true },
    title: { type: String, required: true },
    posterPath: { type: String, default: null },
    backdropPath: { type: String, default: null },
    addedAt: { type: Date, default: Date.now },
  },
  { timestamps: false, collection: "account_watchlist" },
);

accountWatchlistSchema.index(
  { accountId: 1, tmdbId: 1, mediaType: 1 },
  { unique: true },
);
accountWatchlistSchema.index({ accountId: 1, addedAt: -1 });

export type IAccountWatchlist = InferSchemaType<
  typeof accountWatchlistSchema
> & { _id: mongoose.Types.ObjectId };

export const AccountWatchlist: Model<IAccountWatchlist> =
  mongoose.models.AccountWatchlist ??
  mongoose.model<IAccountWatchlist>("AccountWatchlist", accountWatchlistSchema);

const accountSearchSchema = new Schema(
  {
    accountId: { type: Schema.Types.ObjectId, ref: "Account", required: true },
    query: { type: String, required: true, trim: true },
    searchedAt: { type: Date, default: Date.now },
  },
  { timestamps: false, collection: "account_searches" },
);

accountSearchSchema.index({ accountId: 1, searchedAt: -1 });
accountSearchSchema.index({ accountId: 1, query: 1 }, { unique: true });

export type IAccountSearch = InferSchemaType<typeof accountSearchSchema> & {
  _id: mongoose.Types.ObjectId;
};

export const AccountSearch: Model<IAccountSearch> =
  mongoose.models.AccountSearch ??
  mongoose.model<IAccountSearch>("AccountSearch", accountSearchSchema);
