import 'package:flutter/foundation.dart';

import '../core/catalog_api.dart';
import '../models/models.dart';

/// "My List" for the signed-in account, with optimistic toggling.
class LibraryController extends ChangeNotifier {
  LibraryController(this.catalog);
  final CatalogApi catalog;

  List<TitleCard> items = [];
  bool loading = false;
  bool loaded = false;
  final Set<String> _keys = {};

  bool contains(TitleCard c) => _keys.contains(c.key);

  void seed(List<TitleCard> list) {
    items = List.of(list);
    _keys
      ..clear()
      ..addAll(list.map((e) => e.key));
    loaded = true;
    notifyListeners();
  }

  Future<void> refresh() async {
    loading = true;
    notifyListeners();
    try {
      seed(await catalog.watchlist());
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  /// Returns the new state (true = in list).
  Future<bool> toggle(TitleCard c) async {
    final adding = !contains(c);
    _apply(c, adding);
    try {
      adding ? await catalog.addToList(c) : await catalog.removeFromList(c);
    } catch (_) {
      _apply(c, !adding);
      rethrow;
    }
    return adding;
  }

  void _apply(TitleCard c, bool add) {
    if (add) {
      _keys.add(c.key);
      items.insert(0, c);
    } else {
      _keys.remove(c.key);
      items.removeWhere((e) => e.key == c.key);
    }
    notifyListeners();
  }

  void reset() {
    items = [];
    _keys.clear();
    loaded = false;
    notifyListeners();
  }
}
