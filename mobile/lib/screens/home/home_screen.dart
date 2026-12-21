import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../core/catalog_api.dart';
import '../../core/nav.dart';
import '../../models/models.dart';
import '../../state/auth_controller.dart';
import '../../state/library_controller.dart';
import '../../widgets/glass.dart';
import '../../widgets/hero_carousel.dart';
import '../../widgets/logo.dart';
import '../../widgets/posters.dart';
import '../../widgets/shimmer.dart';
import '../../widgets/states.dart';
import '../catalog/catalog_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _scroll = ScrollController();
  final _barOpacity = ValueNotifier<double>(0);
  HomeFeed? _feed;
  String? _error;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() => _barOpacity.value = (_scroll.offset / 220).clamp(0, 1));
    _load();
  }

  @override
  void dispose() {
    _scroll.dispose();
    _barOpacity.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final feed = await context.read<CatalogApi>().home();
      if (!mounted) return;
      context.read<LibraryController>().seed(feed.myList);
      setState(() => _feed = feed);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  void _open(TitleCard c, [String? tag]) => openTitle(context, c, heroTag: tag);

  @override
  Widget build(BuildContext context) {
    final feed = _feed;
    Widget body;
    if (feed == null && _error != null) {
      body = ErrorState(message: _error!, onRetry: _load);
    } else if (feed == null) {
      body = const _HomeSkeleton();
    } else {
      body = RefreshIndicator(
        onRefresh: _load,
        edgeOffset: 100,
        child: CustomScrollView(
          controller: _scroll,
          physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
          slivers: [
            if (feed.hero.isNotEmpty)
              SliverToBoxAdapter(
                child: HeroCarousel(
                  items: feed.hero,
                  onPlay: (c) => openPlayer(context, c),
                  onInfo: (c, tag) => _open(c),
                ),
              ),
            const SliverToBoxAdapter(child: SizedBox(height: 28)),
            if (feed.continueWatching.isNotEmpty)
              SliverToBoxAdapter(child: _ContinueRow(items: feed.continueWatching)),
            SliverToBoxAdapter(
              child: Consumer<LibraryController>(
                builder: (context, lib, _) => lib.items.isEmpty
                    ? const SizedBox()
                    : Padding(
                        padding: const EdgeInsets.only(bottom: 28),
                        child: PosterRow(
                          title: 'My List',
                          rowId: 'mylist',
                          icon: Icons.bookmark_rounded,
                          items: lib.items.take(20).toList(),
                          onOpen: _open,
                        ),
                      ),
              ),
            ),
            SliverList.builder(
              itemCount: feed.rows.length,
              itemBuilder: (context, i) {
                final row = feed.rows[i];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 28),
                  child: PosterRow(
                    title: row.title,
                    rowId: row.id,
                    items: row.items,
                    posterWidth: i == 0 ? 150 : 124,
                    onOpen: _open,
                    onSeeAll: () => Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => CatalogScreen(rowId: row.id, title: row.title),
                    )),
                  ),
                );
              },
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 110)),
          ],
        ),
      );
    }

    return Stack(children: [
      Positioned.fill(child: AnimatedSwitcher(duration: const Duration(milliseconds: 400), child: body)),
      _TopBar(opacity: _barOpacity),
    ]);
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.opacity});
  final ValueNotifier<double> opacity;

  @override
  Widget build(BuildContext context) {
    final account = context.watch<AuthController>().account;
    final top = MediaQuery.paddingOf(context).top;
    return ValueListenableBuilder<double>(
      valueListenable: opacity,
      builder: (context, o, child) => Stack(children: [
        Opacity(
          opacity: o,
          child: Glass(radius: 0, opacity: 0.05, borderColor: Colors.transparent, child: SizedBox(height: top + 60, width: double.infinity)),
        ),
        child!,
      ]),
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, top + 8, 20, 0),
        child: SizedBox(
          height: 44,
          child: Row(children: [
            const TbtLogo(size: 34, showWordmark: false),
            const Spacer(),
            if (account != null)
              Avatar(initial: account.initial, color: account.avatarColor, size: 36, ring: true)
                  .animate()
                  .fadeIn(delay: 300.ms),
          ]),
        ),
      ),
    );
  }
}

class _ContinueRow extends StatelessWidget {
  const _ContinueRow({required this.items});
  final List<LibraryItem> items;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 28),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const SectionHeader(title: 'Continue Watching', icon: Icons.play_circle_outline_rounded),
        SizedBox(
          height: 170,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            physics: const BouncingScrollPhysics(),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (context, i) {
              final it = items[i];
              return ContinueCard(
                item: it,
                onTap: () => openPlayer(context, it.toCard(),
                    season: it.seasonNumber ?? 1, episode: it.episodeNumber ?? 1, episodeTitle: it.episodeTitle),
                onLongPress: () => openTitle(context, it.toCard()),
              ).animate().fadeIn(delay: (60 * i).ms).slideX(begin: 0.2);
            },
          ),
        ),
      ]),
    );
  }
}

class _HomeSkeleton extends StatelessWidget {
  const _HomeSkeleton();

  @override
  Widget build(BuildContext context) {
    return Shimmer(
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.zero,
        children: [
          SkeletonBox(height: MediaQuery.sizeOf(context).height * 0.6, radius: 0),
          const SizedBox(height: 28),
          for (var r = 0; r < 3; r++) ...[
            const Padding(padding: EdgeInsets.only(left: 20, bottom: 12), child: SkeletonBox(width: 160, height: 18)),
            SizedBox(
              height: 186,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                children: List.generate(
                    5, (_) => const Padding(padding: EdgeInsets.only(right: 12), child: SkeletonBox(width: 124, height: 186))),
              ),
            ),
            const SizedBox(height: 28),
          ],
        ],
      ),
    );
  }
}
