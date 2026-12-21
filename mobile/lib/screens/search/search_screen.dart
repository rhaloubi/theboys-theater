import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../core/catalog_api.dart';
import '../../core/nav.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../widgets/posters.dart';
import '../../widgets/shimmer.dart';
import '../../widgets/states.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _ctrl = TextEditingController();
  final _focus = FocusNode();
  final _scroll = ScrollController();
  Timer? _debounce;

  String? _type; // null = all
  List<TitleCard> _results = [];
  List<RecentSearch> _recent = [];
  int _page = 1;
  int _totalPages = 1;
  bool _loading = false;
  bool _loadingMore = false;
  String? _error;
  int _requestId = 0;

  CatalogApi get _api => context.read<CatalogApi>();
  String get _q => _ctrl.text.trim();

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() {}));
    _scroll.addListener(() {
      if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 400) _loadMore();
    });
    _loadRecent();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _ctrl.dispose();
    _focus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _loadRecent() async {
    try {
      final r = await _api.recentSearches();
      if (mounted) setState(() => _recent = r);
    } catch (_) {}
  }

  void _onChanged(String _) {
    _debounce?.cancel();
    setState(() {});
    _debounce = Timer(const Duration(milliseconds: 380), _search);
  }

  Future<void> _search() async {
    final q = _q;
    if (q.length < 2) {
      setState(() {
        _results = [];
        _error = null;
        _loading = false;
      });
      return;
    }
    final id = ++_requestId;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final page = await _api.search(q, type: _type);
      if (!mounted || id != _requestId) return;
      setState(() {
        _results = page.items;
        _page = 1;
        _totalPages = page.totalPages;
      });
    } on ApiException catch (e) {
      if (mounted && id == _requestId) setState(() => _error = e.message);
    } finally {
      if (mounted && id == _requestId) setState(() => _loading = false);
    }
  }

  Future<void> _loadMore() async {
    if (_loading || _loadingMore || _page >= _totalPages || _q.length < 2) return;
    setState(() => _loadingMore = true);
    final id = _requestId;
    try {
      final page = await _api.search(_q, type: _type, page: _page + 1);
      if (!mounted || id != _requestId) return;
      setState(() {
        _results = [..._results, ...page.items];
        _page = page.page;
      });
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  /// Saves the query to this account's private recent searches.
  void _remember() {
    final q = _q;
    if (q.length < 2) return;
    _api.saveSearch(q).then((_) => _loadRecent()).catchError((_) {});
  }

  void _open(TitleCard c, String tag) {
    _remember();
    FocusScope.of(context).unfocus();
    openTitle(context, c, heroTag: tag);
  }

  void _useRecent(String q) {
    _ctrl.text = q;
    _ctrl.selection = TextSelection.collapsed(offset: q.length);
    _search();
  }

  Future<void> _deleteRecent(RecentSearch r) async {
    setState(() => _recent.remove(r));
    try {
      await _api.deleteSearch(r.id);
    } catch (_) {
      _loadRecent();
    }
  }

  Future<void> _clearRecent() async {
    setState(() => _recent = []);
    try {
      await _api.clearSearches();
    } catch (_) {
      _loadRecent();
    }
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return Column(children: [
      SizedBox(height: top + 12),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('SEARCH', style: AppText.display(40)).animate().fadeIn().slideX(begin: -0.1),
          const SizedBox(height: 12),
          _SearchField(controller: _ctrl, focus: _focus, onChanged: _onChanged, onSubmitted: (_) => _remember(),
              onClear: () {
            _ctrl.clear();
            _onChanged('');
          }),
          const SizedBox(height: 12),
          Row(children: [
            for (final (value, label) in const [(null, 'All'), ('movie', 'Movies'), ('tv', 'Series')])
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: _Chip(
                  label: label,
                  selected: _type == value,
                  onTap: () {
                    setState(() => _type = value);
                    _search();
                  },
                ),
              ),
          ]),
        ]),
      ),
      const SizedBox(height: 8),
      Expanded(child: AnimatedSwitcher(duration: const Duration(milliseconds: 300), child: _body())),
    ]);
  }

  Widget _body() {
    if (_q.length < 2) return _recentView();
    if (_loading && _results.isEmpty) {
      return Shimmer(
        key: const ValueKey('loading'),
        child: GridView.builder(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 140, childAspectRatio: 2 / 3, mainAxisSpacing: 14, crossAxisSpacing: 12),
          itemCount: 12,
          itemBuilder: (_, _) => const SkeletonBox(),
        ),
      );
    }
    if (_error != null) return ErrorState(key: const ValueKey('err'), message: _error!, onRetry: _search);
    if (_results.isEmpty) {
      return EmptyState(
        key: const ValueKey('empty'),
        icon: Icons.movie_filter_outlined,
        title: 'Nothing for "$_q"',
        message: 'Try another title, or check the spelling.',
      );
    }
    return PosterGrid(
      key: ValueKey('r-$_type-$_q'),
      controller: _scroll,
      items: _results,
      prefix: 'search',
      onOpen: _open,
      footer: _loadingMore
          ? const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator()))
          : null,
    );
  }

  Widget _recentView() {
    return ListView(
      key: const ValueKey('recent'),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 120),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            color: AppColors.surface,
            border: Border.all(color: AppColors.stroke),
          ),
          child: const Row(children: [
            Icon(Icons.lock_outline_rounded, color: AppColors.success, size: 20),
            SizedBox(width: 10),
            Expanded(
              child: Text('Your searches are private. Nobody else can see them, not even other members.',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 13, height: 1.35)),
            ),
          ]),
        ).animate().fadeIn(),
        const SizedBox(height: 20),
        if (_recent.isNotEmpty) ...[
          Row(children: [
            const Text('Recent searches', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
            const Spacer(),
            TextButton(
              onPressed: _clearRecent,
              style: TextButton.styleFrom(foregroundColor: AppColors.textMuted),
              child: const Text('Clear all'),
            ),
          ]),
          ...List.generate(_recent.length, (i) {
            final r = _recent[i];
            return ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.history_rounded, color: AppColors.textFaint),
              title: Text(r.query),
              trailing: IconButton(
                icon: const Icon(Icons.close_rounded, size: 18, color: AppColors.textFaint),
                onPressed: () => _deleteRecent(r),
              ),
              onTap: () => _useRecent(r.query),
            ).animate().fadeIn(delay: (30 * i).ms).slideX(begin: 0.1);
          }),
        ],
      ],
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({required this.controller, required this.focus, required this.onChanged, required this.onSubmitted, required this.onClear});
  final TextEditingController controller;
  final FocusNode focus;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmitted;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final focused = focus.hasFocus;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      height: 54,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: focused ? AppColors.pink : AppColors.stroke, width: focused ? 1.5 : 1),
        boxShadow: focused ? [BoxShadow(color: AppColors.pink.withValues(alpha: 0.25), blurRadius: 20)] : null,
      ),
      child: Row(children: [
        const SizedBox(width: 14),
        Icon(Icons.search_rounded, color: focused ? AppColors.pink : AppColors.textFaint),
        const SizedBox(width: 10),
        Expanded(
          child: TextField(
            controller: controller,
            focusNode: focus,
            onChanged: onChanged,
            onSubmitted: onSubmitted,
            textInputAction: TextInputAction.search,
            style: const TextStyle(fontSize: 16),
            decoration: const InputDecoration(
              border: InputBorder.none,
              hintText: 'Movies, series…',
              hintStyle: TextStyle(color: AppColors.textFaint),
            ),
          ),
        ),
        if (controller.text.isNotEmpty)
          IconButton(icon: const Icon(Icons.cancel_rounded, color: AppColors.textFaint), onPressed: onClear),
      ]),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          gradient: selected ? AppColors.brand : null,
          color: selected ? null : AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: selected ? Colors.transparent : AppColors.stroke),
        ),
        child: Text(label, style: TextStyle(fontWeight: selected ? FontWeight.w700 : FontWeight.w500)),
      ),
    );
  }
}
