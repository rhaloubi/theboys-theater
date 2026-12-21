// Plain data classes mirroring the /api/v1/mobile responses.

int _int(dynamic v, [int fallback = 0]) => v is num ? v.toInt() : fallback;
int? _intOrNull(dynamic v) => v is num ? v.toInt() : null;
double _double(dynamic v) => v is num ? v.toDouble() : 0;
String? _str(dynamic v) => v is String && v.isNotEmpty ? v : null;
List<Map<String, dynamic>> _list(dynamic v) =>
    v is List ? v.whereType<Map<String, dynamic>>().toList() : const [];

class Account {
  Account({
    required this.id,
    required this.email,
    required this.displayName,
    required this.avatarColor,
    required this.role,
    required this.status,
    required this.hasPin,
    required this.pinVerified,
  });

  final String id;
  final String email;
  final String displayName;
  final String avatarColor;
  final String role;
  final String status;
  final bool hasPin;
  final bool pinVerified;

  bool get isAdmin => role == 'admin';
  String get initial =>
      displayName.isEmpty ? '?' : displayName.substring(0, 1).toUpperCase();

  factory Account.fromJson(Map<String, dynamic> j) => Account(
        id: j['id'] as String? ?? '',
        email: j['email'] as String? ?? '',
        displayName: j['displayName'] as String? ?? '',
        avatarColor: j['avatarColor'] as String? ?? '#e50914',
        role: j['role'] as String? ?? 'user',
        status: j['status'] as String? ?? 'approved',
        hasPin: j['hasPin'] == true,
        pinVerified: j['pinVerified'] != false,
      );
}

class TitleCard {
  TitleCard({
    required this.tmdbId,
    required this.mediaType,
    required this.title,
    this.posterPath,
    this.backdropPath,
    this.overview = '',
    this.voteAverage = 0,
    this.releaseDate,
  });

  final int tmdbId;
  final String mediaType;
  final String title;
  final String? posterPath;
  final String? backdropPath;
  final String overview;
  final double voteAverage;
  final String? releaseDate;

  bool get isTv => mediaType == 'tv';
  String get key => '$mediaType:$tmdbId';
  String? get year =>
      (releaseDate != null && releaseDate!.length >= 4) ? releaseDate!.substring(0, 4) : null;

  factory TitleCard.fromJson(Map<String, dynamic> j) => TitleCard(
        tmdbId: _int(j['tmdbId']),
        mediaType: j['mediaType'] as String? ?? 'movie',
        title: j['title'] as String? ?? 'Untitled',
        posterPath: _str(j['posterPath']),
        backdropPath: _str(j['backdropPath']),
        overview: j['overview'] as String? ?? '',
        voteAverage: _double(j['voteAverage']),
        releaseDate: _str(j['releaseDate']),
      );
}

class LibraryItem {
  LibraryItem({
    required this.id,
    required this.tmdbId,
    required this.mediaType,
    required this.title,
    this.posterPath,
    this.backdropPath,
    this.seasonNumber,
    this.episodeNumber,
    this.episodeTitle,
    required this.watchedAt,
  });

  final String id;
  final int tmdbId;
  final String mediaType;
  final String title;
  final String? posterPath;
  final String? backdropPath;
  final int? seasonNumber;
  final int? episodeNumber;
  final String? episodeTitle;
  final DateTime watchedAt;

  bool get isTv => mediaType == 'tv';
  String? get episodeLabel => isTv && seasonNumber != null
      ? 'S$seasonNumber · E$episodeNumber${episodeTitle != null ? '  $episodeTitle' : ''}'
      : null;

  TitleCard toCard() => TitleCard(
        tmdbId: tmdbId,
        mediaType: mediaType,
        title: title,
        posterPath: posterPath,
        backdropPath: backdropPath,
      );

  factory LibraryItem.fromJson(Map<String, dynamic> j) => LibraryItem(
        id: j['id'] as String? ?? '',
        tmdbId: _int(j['tmdbId']),
        mediaType: j['mediaType'] as String? ?? 'movie',
        title: j['title'] as String? ?? '',
        posterPath: _str(j['posterPath']),
        backdropPath: _str(j['backdropPath']),
        seasonNumber: _intOrNull(j['seasonNumber']),
        episodeNumber: _intOrNull(j['episodeNumber']),
        episodeTitle: _str(j['episodeTitle']),
        watchedAt: DateTime.tryParse(j['watchedAt'] as String? ?? '')?.toLocal() ?? DateTime.now(),
      );
}

class CatalogRow {
  CatalogRow({required this.id, required this.title, required this.items});
  final String id;
  final String title;
  final List<TitleCard> items;

  factory CatalogRow.fromJson(Map<String, dynamic> j) => CatalogRow(
        id: j['id'] as String? ?? '',
        title: j['title'] as String? ?? '',
        items: _list(j['items']).map(TitleCard.fromJson).toList(),
      );
}

class HomeFeed {
  HomeFeed({
    required this.hero,
    required this.continueWatching,
    required this.myList,
    required this.rows,
  });

  final List<TitleCard> hero;
  final List<LibraryItem> continueWatching;
  final List<TitleCard> myList;
  final List<CatalogRow> rows;

  factory HomeFeed.fromJson(Map<String, dynamic> j) => HomeFeed(
        hero: _list(j['hero']).map(TitleCard.fromJson).toList(),
        continueWatching: _list(j['continueWatching']).map(LibraryItem.fromJson).toList(),
        myList: _list(j['myList']).map(TitleCard.fromJson).toList(),
        rows: _list(j['rows']).map(CatalogRow.fromJson).toList(),
      );
}

class CastMember {
  CastMember({required this.name, this.character, this.profilePath});
  final String name;
  final String? character;
  final String? profilePath;

  factory CastMember.fromJson(Map<String, dynamic> j) => CastMember(
        name: j['name'] as String? ?? '',
        character: _str(j['character']),
        profilePath: _str(j['profilePath']),
      );
}

class SeasonSummary {
  SeasonSummary({required this.seasonNumber, required this.name, required this.episodeCount});
  final int seasonNumber;
  final String name;
  final int episodeCount;

  factory SeasonSummary.fromJson(Map<String, dynamic> j) => SeasonSummary(
        seasonNumber: _int(j['seasonNumber'], 1),
        name: j['name'] as String? ?? 'Season',
        episodeCount: _int(j['episodeCount']),
      );
}

class TitleDetail {
  TitleDetail({
    required this.card,
    this.tagline,
    required this.overview,
    this.runtime,
    required this.voteAverage,
    required this.genres,
    this.director,
    this.trailerYoutubeKey,
    required this.cast,
    required this.seasons,
    required this.moreLikeThis,
    required this.inMyList,
    this.lastWatched,
  });

  final TitleCard card;
  final String? tagline;
  final String overview;
  final int? runtime;
  final double voteAverage;
  final List<String> genres;
  final String? director;
  final String? trailerYoutubeKey;
  final List<CastMember> cast;
  final List<SeasonSummary> seasons;
  final List<TitleCard> moreLikeThis;
  final bool inMyList;
  final LibraryItem? lastWatched;

  factory TitleDetail.fromJson(Map<String, dynamic> j) => TitleDetail(
        card: TitleCard.fromJson(j),
        tagline: _str(j['tagline']),
        overview: j['overview'] as String? ?? '',
        runtime: _intOrNull(j['runtime']),
        voteAverage: _double(j['voteAverage']),
        genres: (j['genres'] as List?)?.whereType<String>().toList() ?? const [],
        director: _str(j['director']),
        trailerYoutubeKey: _str(j['trailerYoutubeKey']),
        cast: _list(j['cast']).map(CastMember.fromJson).toList(),
        seasons: _list(j['seasons']).map(SeasonSummary.fromJson).toList(),
        moreLikeThis: _list(j['moreLikeThis']).map(TitleCard.fromJson).toList(),
        inMyList: j['inMyList'] == true,
        lastWatched: j['lastWatched'] is Map<String, dynamic>
            ? LibraryItem.fromJson(j['lastWatched'] as Map<String, dynamic>)
            : null,
      );
}

class Episode {
  Episode({
    required this.episodeNumber,
    required this.name,
    required this.overview,
    this.stillPath,
    this.runtime,
    required this.watched,
  });

  final int episodeNumber;
  final String name;
  final String overview;
  final String? stillPath;
  final int? runtime;
  final bool watched;

  factory Episode.fromJson(Map<String, dynamic> j) => Episode(
        episodeNumber: _int(j['episodeNumber'], 1),
        name: j['name'] as String? ?? '',
        overview: j['overview'] as String? ?? '',
        stillPath: _str(j['stillPath']),
        runtime: _intOrNull(j['runtime']),
        watched: j['watched'] == true,
      );
}

class RecentSearch {
  RecentSearch({required this.id, required this.query});
  final String id;
  final String query;

  factory RecentSearch.fromJson(Map<String, dynamic> j) =>
      RecentSearch(id: j['id'] as String? ?? '', query: j['query'] as String? ?? '');
}

class Paged<T> {
  Paged(this.items, this.page, this.totalPages, {this.nextCursor});
  final List<T> items;
  final int page;
  final int totalPages;
  final String? nextCursor;
  bool get hasMore => nextCursor != null || page < totalPages;
}
