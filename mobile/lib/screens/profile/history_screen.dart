import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../core/catalog_api.dart';
import '../../core/config.dart';
import '../../core/nav.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../widgets/buttons.dart';
import '../../widgets/posters.dart';
import '../../widgets/states.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final _scroll = ScrollController();
  final List<LibraryItem> _items = [];
  String? _cursor;
  bool _hasMore = true;
  bool _loading = false;
  String? _error;

  CatalogApi get _api => context.read<CatalogApi>();

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 300) _more();
    });
    _more();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _more() async {
    if (_loading || !_hasMore) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final p = await _api.history(cursor: _cursor);
      if (!mounted) return;
      setState(() {
        _items.addAll(p.items);
        _cursor = p.nextCursor;
        _hasMore = p.nextCursor != null;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _clearAll() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear watch history?'),
        content: const Text('This permanently deletes your whole history and "Continue watching".',
            style: TextStyle(color: AppColors.textMuted)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.pink),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await _api.clearHistory();
      if (mounted) {
        setState(() {
          _items.clear();
          _hasMore = false;
        });
        showToast(context, 'History cleared');
      }
    } on ApiException catch (e) {
      if (mounted) showToast(context, e.message, icon: Icons.error_outline);
    }
  }

  String _dayLabel(DateTime d) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(d.year, d.month, d.day);
    final diff = today.difference(day).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';
    if (diff < 7) return const ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'][d.weekday - 1];
    return '${d.day}/${d.month}/${d.year}';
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
            Expanded(child: Text('WATCH HISTORY', style: AppText.display(32))),
            if (_items.isNotEmpty)
              IconButton(
                tooltip: 'Clear all',
                icon: const Icon(Icons.delete_sweep_rounded, color: AppColors.textMuted),
                onPressed: _clearAll,
              ),
          ]),
        ),
        Expanded(
          child: _items.isEmpty && _error != null
              ? ErrorState(message: _error!, onRetry: _more)
              : _items.isEmpty && _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _items.isEmpty
                      ? const EmptyState(
                          icon: Icons.history_toggle_off_rounded,
                          title: 'Nothing watched yet',
                          message: 'What you play shows up here. Only you can see it.',
                        )
                      : ListView.builder(
                          controller: _scroll,
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 40),
                          itemCount: _items.length + (_hasMore ? 1 : 0),
                          itemBuilder: (context, i) {
                            if (i >= _items.length) {
                              return const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator()));
                            }
                            final it = _items[i];
                            final label = _dayLabel(it.watchedAt);
                            final showHeader = i == 0 || _dayLabel(_items[i - 1].watchedAt) != label;
                            return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              if (showHeader)
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
                                  child: Text(label.toUpperCase(),
                                      style: const TextStyle(color: AppColors.textFaint, fontWeight: FontWeight.w700, letterSpacing: 1.3, fontSize: 12)),
                                ),
                              Dismissible(
                                key: ValueKey(it.id),
                                direction: DismissDirection.endToStart,
                                background: Container(
                                  alignment: Alignment.centerRight,
                                  padding: const EdgeInsets.only(right: 24),
                                  decoration: BoxDecoration(color: AppColors.pink.withValues(alpha: 0.25), borderRadius: BorderRadius.circular(16)),
                                  child: const Icon(Icons.delete_rounded),
                                ),
                                onDismissed: (_) {
                                  setState(() => _items.removeAt(i));
                                  _api.deleteHistoryItem(it.id).catchError((_) {});
                                },
                                child: _HistoryTile(item: it),
                              ),
                            ]).animate().fadeIn(delay: (20 * (i % 15)).ms);
                          },
                        ),
        ),
      ]),
    );
  }
}

class _HistoryTile extends StatelessWidget {
  const _HistoryTile({required this.item});
  final LibraryItem item;

  @override
  Widget build(BuildContext context) {
    final t = TimeOfDay.fromDateTime(item.watchedAt).format(context);
    return Pressable(
      scale: 0.97,
      onTap: () => openTitle(context, item.toCard()),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.stroke),
        ),
        child: Row(children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(width: 48, height: 72, child: NetImage(url: tmdbImage(item.posterPath, 'w185'))),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
              if (item.episodeLabel != null)
                Text(item.episodeLabel!, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: AppColors.textMuted, fontSize: 13)),
              const SizedBox(height: 2),
              Text(t, style: const TextStyle(color: AppColors.textFaint, fontSize: 12)),
            ]),
          ),
          IconButton(
            icon: const Icon(Icons.play_circle_fill_rounded, color: AppColors.pink, size: 32),
            onPressed: () => openPlayer(context, item.toCard(),
                season: item.seasonNumber ?? 1, episode: item.episodeNumber ?? 1, episodeTitle: item.episodeTitle),
          ),
        ]),
      ),
    );
  }
}
