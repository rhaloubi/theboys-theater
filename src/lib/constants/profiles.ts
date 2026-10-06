export const MAX_PROFILES = 15;

export const PROFILE_AVATAR_COLORS = [
  "#e50914",
  "#0071eb",
  "#46d369",
  "#ffa500",
  "#b469ff",
  "#00bcd4",
  "#ff6b6b",
  "#f5c518",
  "#e91e63",
  "#8bc34a",
  "#ff5722",
  "#03a9f4",
  "#9c27b0",
  "#cddc39",
  "#795548",
] as const;

/** Dedupe window for watch events (React Strict Mode double-mount). */
export const WATCH_DEDUPE_MS = 3 * 60 * 1000;
