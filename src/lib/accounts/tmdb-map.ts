/** Compact TMDB shapes for the mobile app. */

export interface TmdbListItem {
  id: number;
  media_type?: string;
  title?: string;
  name?: string;
  poster_path?: string | null;
  backdrop_path?: string | null;
  overview?: string;
  vote_average?: number;
  release_date?: string;
  first_air_date?: string;
  genre_ids?: number[];
}

export interface TitleCard {
  tmdbId: number;
  mediaType: "movie" | "tv";
  title: string;
  posterPath: string | null;
  backdropPath: string | null;
  overview: string;
  voteAverage: number;
  releaseDate: string | null;
  genreIds: number[];
}

export function toCard(
  item: TmdbListItem,
  fallbackType?: "movie" | "tv",
): TitleCard | null {
  const mediaType =
    item.media_type === "movie" || item.media_type === "tv"
      ? item.media_type
      : fallbackType;
  if (!mediaType) return null;
  return {
    tmdbId: item.id,
    mediaType,
    title: item.title ?? item.name ?? "Untitled",
    posterPath: item.poster_path ?? null,
    backdropPath: item.backdrop_path ?? null,
    overview: item.overview ?? "",
    voteAverage: Math.round((item.vote_average ?? 0) * 10) / 10,
    releaseDate: item.release_date || item.first_air_date || null,
    genreIds: item.genre_ids ?? [],
  };
}

export function toCards(
  items: TmdbListItem[] | undefined,
  fallbackType?: "movie" | "tv",
): TitleCard[] {
  return (items ?? [])
    .map((i) => toCard(i, fallbackType))
    .filter((c): c is TitleCard => c !== null);
}

export interface CatalogRowDef {
  id: string;
  title: string;
  path: string;
  mediaType?: "movie" | "tv";
  params?: Record<string, string | number>;
}

export const CATALOG_ROWS: CatalogRowDef[] = [
  { id: "trending", title: "Trending This Week", path: "/trending/all/week" },
  { id: "now-playing", title: "New in Cinemas", path: "/movie/now_playing", mediaType: "movie" },
  { id: "popular-tv", title: "Binge-worthy Series", path: "/tv/popular", mediaType: "tv" },
  { id: "popular-movies", title: "Popular Movies", path: "/movie/popular", mediaType: "movie" },
  { id: "top-rated-movies", title: "All-time Greats", path: "/movie/top_rated", mediaType: "movie" },
  { id: "top-rated-tv", title: "Critically Acclaimed TV", path: "/tv/top_rated", mediaType: "tv" },
  { id: "action", title: "Adrenaline Rush", path: "/discover/movie", mediaType: "movie", params: { with_genres: 28, sort_by: "popularity.desc" } },
  { id: "comedy", title: "Laugh Out Loud", path: "/discover/movie", mediaType: "movie", params: { with_genres: 35, sort_by: "popularity.desc" } },
  { id: "scifi", title: "Mind-Bending Sci-Fi", path: "/discover/movie", mediaType: "movie", params: { with_genres: 878, sort_by: "popularity.desc" } },
  { id: "horror", title: "Lights Off", path: "/discover/movie", mediaType: "movie", params: { with_genres: 27, sort_by: "popularity.desc" } },
  { id: "animation", title: "Animated Worlds", path: "/discover/movie", mediaType: "movie", params: { with_genres: 16, sort_by: "popularity.desc" } },
  { id: "crime-tv", title: "Crime Shows", path: "/discover/tv", mediaType: "tv", params: { with_genres: 80, sort_by: "popularity.desc" } },
];

export function findCatalogRow(id: string): CatalogRowDef | undefined {
  return CATALOG_ROWS.find((r) => r.id === id);
}
