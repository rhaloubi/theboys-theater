import '../models/models.dart';
import 'api_client.dart';

/// Content + personal library endpoints. Everything is scoped server-side
/// to the signed-in account.
class CatalogApi {
  CatalogApi(this._api);
  final ApiClient _api;

  List<Map<String, dynamic>> _items(Map<String, dynamic> j) =>
      (j['items'] as List? ?? const []).whereType<Map<String, dynamic>>().toList();

  Future<HomeFeed> home() async => HomeFeed.fromJson(await _api.get('/home'));

  Future<Paged<TitleCard>> catalogRow(String rowId, {int page = 1}) async {
    final j = await _api.get('/catalog/$rowId', query: {'page': page});
    return Paged(_items(j).map(TitleCard.fromJson).toList(), page, (j['totalPages'] as num?)?.toInt() ?? 1);
  }

  Future<Paged<TitleCard>> search(String q, {String? type, int page = 1}) async {
    final j = await _api.get('/search', query: {'q': q, 'page': page, 'type': ?type});
    return Paged(_items(j).map(TitleCard.fromJson).toList(), page, (j['totalPages'] as num?)?.toInt() ?? 1);
  }

  Future<List<RecentSearch>> recentSearches() async =>
      _items(await _api.get('/searches')).map(RecentSearch.fromJson).toList();

  Future<void> saveSearch(String query) => _api.post('/searches', data: {'query': query});

  Future<void> deleteSearch(String id) => _api.delete('/searches', query: {'id': id});

  Future<void> clearSearches() => _api.delete('/searches');

  Future<TitleDetail> title(String mediaType, int id) async {
    final j = await _api.get('/title/$mediaType/$id');
    return TitleDetail.fromJson(j['title'] as Map<String, dynamic>);
  }

  Future<List<Episode>> season(int tvId, int season) async {
    final j = await _api.get('/title/tv/$tvId/season/$season');
    return (j['episodes'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(Episode.fromJson)
        .toList();
  }

  Future<Paged<LibraryItem>> history({String? cursor}) async {
    final j = await _api.get('/history', query: {'limit': 30, 'cursor': ?cursor});
    return Paged(_items(j).map(LibraryItem.fromJson).toList(), 1, 1,
        nextCursor: j['nextCursor'] as String?);
  }

  Future<void> logWatch({
    required TitleCard card,
    int? season,
    int? episode,
    String? episodeTitle,
  }) =>
      _api.post('/history', data: {
        'tmdbId': card.tmdbId,
        'mediaType': card.mediaType,
        'title': card.title,
        'posterPath': card.posterPath,
        'backdropPath': card.backdropPath,
        if (card.isTv) 'seasonNumber': season ?? 1,
        if (card.isTv) 'episodeNumber': episode ?? 1,
        if (card.isTv && episodeTitle != null) 'episodeTitle': episodeTitle,
      });

  Future<void> deleteHistoryItem(String id) => _api.delete('/history/$id');

  Future<void> clearHistory() => _api.delete('/history');

  Future<List<TitleCard>> watchlist() async =>
      _items(await _api.get('/watchlist')).map(TitleCard.fromJson).toList();

  Future<void> addToList(TitleCard c) => _api.post('/watchlist', data: {
        'tmdbId': c.tmdbId,
        'mediaType': c.mediaType,
        'title': c.title,
        'posterPath': c.posterPath,
        'backdropPath': c.backdropPath,
      });

  Future<void> removeFromList(TitleCard c) =>
      _api.delete('/watchlist/${c.tmdbId}', query: {'mediaType': c.mediaType});
}
