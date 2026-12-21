import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../core/catalog_api.dart';
import '../../core/nav.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../widgets/buttons.dart';
import '../../widgets/posters.dart';
import '../../widgets/states.dart';

/// "See all" for a home row, with infinite scroll.
class CatalogScreen extends StatefulWidget {
  const CatalogScreen({super.key, required this.rowId, required this.title});
  final String rowId;
  final String title;

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  final _scroll = ScrollController();
  final List<TitleCard> _items = [];
  int _page = 0;
  int _total = 1;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 500) _more();
    });
    _more();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _more() async {
    if (_loading || _page >= _total) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final p = await context.read<CatalogApi>().catalogRow(widget.rowId, page: _page + 1);
      if (!mounted) return;
      setState(() {
        final seen = _items.map((e) => e.key).toSet();
        _items.addAll(p.items.where((e) => seen.add(e.key)));
        _page = p.page;
        _total = p.totalPages;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return Scaffold(
      body: Column(children: [
        Padding(
          padding: EdgeInsets.fromLTRB(16, top + 8, 16, 8),
          child: Row(children: [
            CircleIconButton(icon: Icons.arrow_back_rounded, onTap: () => Navigator.pop(context)),
            const SizedBox(width: 14),
            Expanded(child: Text(widget.title.toUpperCase(), maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.display(32))),
          ]),
        ),
        Expanded(
          child: _items.isEmpty && _error != null
              ? ErrorState(message: _error!, onRetry: _more)
              : _items.isEmpty
                  ? const Center(child: CircularProgressIndicator())
                  : PosterGrid(
                      controller: _scroll,
                      items: _items,
                      prefix: 'cat-${widget.rowId}',
                      onOpen: (c, tag) => openTitle(context, c, heroTag: tag),
                      footer: _loading
                          ? const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator()))
                          : null,
                    ),
        ),
      ]),
    );
  }
}
