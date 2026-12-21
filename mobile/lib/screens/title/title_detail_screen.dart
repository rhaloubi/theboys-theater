import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../core/catalog_api.dart';
import '../../core/config.dart';
import '../../core/nav.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../state/library_controller.dart';
import '../../widgets/buttons.dart';
import '../../widgets/posters.dart';
import '../../widgets/shimmer.dart';
import '../../widgets/states.dart';

class TitleDetailScreen extends StatefulWidget {
  const TitleDetailScreen({super.key, required this.card, this.heroTag});
  final TitleCard card;
  final String? heroTag;

  @override
  State<TitleDetailScreen> createState() => _TitleDetailScreenState();
}

class _TitleDetailScreenState extends State<TitleDetailScreen> {
  final _scroll = ScrollController();
  final _offset = ValueNotifier<double>(0);
  TitleDetail? _detail;
  String? _error;

  int _season = 1;
  List<Episode>? _episodes;
  bool _episodesLoading = false;
  bool _expanded = false;

  CatalogApi get _api => context.read<CatalogApi>();
  TitleCard get _card => _detail?.card ?? widget.card;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() => _offset.value = _scroll.offset);
    _load();
  }

  @override
  void dispose() {
    _scroll.dispose();
    _offset.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final d = await _api.title(widget.card.mediaType, widget.card.tmdbId);
      if (!mounted) return;
      setState(() {
        _detail = d;
        if (d.seasons.isNotEmpty) {
          final last = d.lastWatched?.seasonNumber;
          _season = d.seasons.any((s) => s.seasonNumber == last) ? last! : d.seasons.first.seasonNumber;
        }
      });
      if (d.card.isTv && d.seasons.isNotEmpty) _loadSeason(_season);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _loadSeason(int s) async {
    setState(() {
      _season = s;
      _episodesLoading = true;
    });
    try {
      final eps = await _api.season(_card.tmdbId, s);
      if (mounted && _season == s) setState(() => _episodes = eps);
    } catch (_) {
      if (mounted && _season == s) setState(() => _episodes = []);
    } finally {
      if (mounted && _season == s) setState(() => _episodesLoading = false);
    }
  }

  Future<void> _toggleList() async {
    final lib = context.read<LibraryController>();
    try {
      final added = await lib.toggle(_card);
      if (mounted) showToast(context, added ? 'Added to My List' : 'Removed from My List');
    } catch (_) {
      if (mounted) showToast(context, "Couldn't update My List", icon: Icons.error_outline);
    }
  }

  Future<void> _play({int? season, int? episode, String? episodeTitle}) async {
    final last = _detail?.lastWatched;
    await openPlayer(
      context,
      _card,
      season: season ?? last?.seasonNumber ?? _detail?.seasons.firstOrNull?.seasonNumber ?? 1,
      episode: episode ?? last?.episodeNumber ?? 1,
      episodeTitle: episodeTitle ?? (season == null ? last?.episodeTitle : null),
    );
    if (mounted) {
      _load(); // refresh "resume" + watched ticks
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final headerH = size.height * 0.52;
    final d = _detail;
    final card = _card;

    return Scaffold(
      body: Stack(children: [
        // Parallax backdrop.
        ValueListenableBuilder<double>(
          valueListenable: _offset,
          builder: (_, o, child) => Transform.translate(
            offset: Offset(0, -o * 0.45),
            child: Transform.scale(scale: o < 0 ? 1 + (-o / 400) : 1, alignment: Alignment.topCenter, child: child),
          ),
          child: SizedBox(
            height: headerH,
            width: double.infinity,
            child: Stack(fit: StackFit.expand, children: [
              NetImage(url: tmdbImage(card.backdropPath ?? card.posterPath, 'w1280'), alignment: Alignment.topCenter),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x9907070B), Colors.transparent, Color(0xCC07070B), AppColors.bg],
                    stops: [0, 0.3, 0.8, 1],
                  ),
                ),
              ),
            ]),
          ),
        ),
        CustomScrollView(
          controller: _scroll,
          physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
          slivers: [
            SliverToBoxAdapter(child: SizedBox(height: headerH - 150)),
            SliverToBoxAdapter(child: _header(card, d)),
            if (d == null && _error == null) SliverToBoxAdapter(child: _skeleton()),
            if (_error != null)
              SliverToBoxAdapter(child: SizedBox(height: 360, child: ErrorState(message: _error!, onRetry: _load))),
            if (d != null) ..._content(d),
            const SliverToBoxAdapter(child: SizedBox(height: 60)),
          ],
        ),
        // Floating back button.
        Positioned(
          top: MediaQuery.paddingOf(context).top + 8,
          left: 16,
          child: CircleIconButton(icon: Icons.arrow_back_rounded, onTap: () => Navigator.pop(context)),
        ),
      ]),
    );
  }

  Widget _header(TitleCard card, TitleDetail? d) {
    Widget poster = ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(width: 120, height: 180, child: NetImage(url: tmdbImage(card.posterPath, 'w342'), fallbackText: card.title)),
    );
    if (widget.heroTag != null) poster = Hero(tag: widget.heroTag!, child: poster);

    final meta = <String>[
      ?card.year,
      if (d?.runtime != null && d!.runtime! > 0) card.isTv ? '${d.runtime}m / ep' : '${d.runtime! ~/ 60}h ${d.runtime! % 60}m',
      if (d != null && d.seasons.isNotEmpty) '${d.seasons.length} season${d.seasons.length == 1 ? '' : 's'}',
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            boxShadow: const [BoxShadow(color: Colors.black87, blurRadius: 30, offset: Offset(0, 12))],
          ),
          child: poster,
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(card.isTv ? 'SERIES' : 'FILM',
                style: const TextStyle(color: AppColors.pink, fontWeight: FontWeight.w800, letterSpacing: 2, fontSize: 12)),
            const SizedBox(height: 4),
            Text(card.title.toUpperCase(), maxLines: 3, overflow: TextOverflow.ellipsis, style: AppText.display(36)),
            const SizedBox(height: 8),
            Wrap(spacing: 10, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
              if ((d?.voteAverage ?? card.voteAverage) > 0)
                Row(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.star_rounded, color: AppColors.gold, size: 18),
                  const SizedBox(width: 2),
                  Text((d?.voteAverage ?? card.voteAverage).toStringAsFixed(1),
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                ]),
              ...meta.map((m) => Text(m, style: const TextStyle(color: AppColors.textMuted))),
            ]),
          ]).animate().fadeIn(duration: 400.ms).slideX(begin: 0.1),
        ),
      ]),
    );
  }

  List<Widget> _content(TitleDetail d) {
    final last = d.lastWatched;
    final resumeLabel = d.card.isTv && last != null
        ? 'Resume S${last.seasonNumber}:E${last.episodeNumber}'
        : (last != null ? 'Watch again' : 'Play');

    Widget section(Widget child, int i) =>
        child.animate().fadeIn(delay: (80 * i).ms, duration: 400.ms).slideY(begin: 0.08, curve: Curves.easeOutCubic);

    return [
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 0),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            section(GradientButton(label: resumeLabel, icon: Icons.play_arrow_rounded, onPressed: () => _play()), 0),
            const SizedBox(height: 12),
            section(
              Row(children: [
                Expanded(
                  child: Consumer<LibraryController>(builder: (context, lib, _) {
                    final inList = lib.loaded ? lib.contains(d.card) : d.inMyList;
                    return GlassButton(
                      label: inList ? 'In My List' : 'My List',
                      icon: inList ? Icons.check_rounded : Icons.add_rounded,
                      height: 50,
                      onPressed: _toggleList,
                    );
                  }),
                ),
                if (d.trailerYoutubeKey != null) ...[
                  const SizedBox(width: 12),
                  Expanded(
                    child: GlassButton(
                      label: 'Trailer',
                      icon: Icons.movie_outlined,
                      height: 50,
                      onPressed: () => openTrailer(context, d.trailerYoutubeKey!, d.card.title),
                    ),
                  ),
                ],
              ]),
              1,
            ),
            const SizedBox(height: 22),
            if (d.genres.isNotEmpty)
              section(
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: d.genres
                      .map((g) => Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: AppColors.stroke),
                              color: AppColors.surface,
                            ),
                            child: Text(g, style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                          ))
                      .toList(),
                ),
                2,
              ),
            if (d.tagline != null) ...[
              const SizedBox(height: 18),
              section(
                Text('"${d.tagline}"',
                    style: const TextStyle(fontStyle: FontStyle.italic, color: AppColors.textMuted, fontSize: 15)),
                3,
              ),
            ],
            if (d.overview.isNotEmpty) ...[
              const SizedBox(height: 12),
              section(
                GestureDetector(
                  onTap: () => setState(() => _expanded = !_expanded),
                  child: AnimatedSize(
                    duration: const Duration(milliseconds: 300),
                    alignment: Alignment.topCenter,
                    child: Text(
                      d.overview,
                      maxLines: _expanded ? null : 4,
                      overflow: _expanded ? null : TextOverflow.ellipsis,
                      style: const TextStyle(height: 1.55, fontSize: 15),
                    ),
                  ),
                ),
                4,
              ),
            ],
            if (d.director != null) ...[
              const SizedBox(height: 10),
              Text.rich(TextSpan(children: [
                TextSpan(text: d.card.isTv ? 'Created by  ' : 'Directed by  ', style: const TextStyle(color: AppColors.textFaint)),
                TextSpan(text: d.director, style: const TextStyle(fontWeight: FontWeight.w600)),
              ])),
            ],
            const SizedBox(height: 28),
          ]),
        ),
      ),
      if (d.card.isTv && d.seasons.isNotEmpty) ..._episodesSection(d),
      if (d.cast.isNotEmpty) SliverToBoxAdapter(child: _castRow(d.cast)),
      if (d.moreLikeThis.isNotEmpty)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(top: 8),
            child: PosterRow(
              title: 'More Like This',
              rowId: 'more-${d.card.key}',
              items: d.moreLikeThis,
              onOpen: (c, tag) => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => TitleDetailScreen(card: c, heroTag: tag),
              )),
            ),
          ),
        ),
    ];
  }

  List<Widget> _episodesSection(TitleDetail d) {
    return [
      SliverToBoxAdapter(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SectionHeader(title: 'Episodes'),
          SizedBox(
            height: 40,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              itemCount: d.seasons.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, i) {
                final s = d.seasons[i];
                final active = s.seasonNumber == _season;
                return GestureDetector(
                  onTap: () => _loadSeason(s.seasonNumber),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      gradient: active ? AppColors.brand : null,
                      color: active ? null : AppColors.surface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: active ? Colors.transparent : AppColors.stroke),
                    ),
                    child: Text('Season ${s.seasonNumber}',
                        style: TextStyle(fontWeight: active ? FontWeight.w700 : FontWeight.w500)),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 14),
        ]),
      ),
      if (_episodesLoading && _episodes == null)
        const SliverToBoxAdapter(child: Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator())))
      else
        SliverList.builder(
          itemCount: _episodes?.length ?? 0,
          itemBuilder: (context, i) {
            final e = _episodes![i];
            return _EpisodeTile(
              key: ValueKey('$_season-${e.episodeNumber}'),
              episode: e,
              onTap: () => _play(season: _season, episode: e.episodeNumber, episodeTitle: e.name),
            ).animate().fadeIn(delay: (30 * i.clamp(0, 10)).ms).slideX(begin: 0.06);
          },
        ),
      const SliverToBoxAdapter(child: SizedBox(height: 24)),
    ];
  }

  Widget _castRow(List<CastMember> cast) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 28),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const SectionHeader(title: 'Cast'),
        SizedBox(
          height: 130,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: cast.length,
            separatorBuilder: (_, _) => const SizedBox(width: 14),
            itemBuilder: (context, i) {
              final c = cast[i];
              return SizedBox(
                width: 76,
                child: Column(children: [
                  ClipOval(
                    child: SizedBox(
                      width: 68,
                      height: 68,
                      child: NetImage(url: tmdbImage(c.profilePath, 'w185'), fallbackText: c.name.isNotEmpty ? c.name[0] : null),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(c.name, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                  if (c.character != null)
                    Text(c.character!, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 11, color: AppColors.textFaint)),
                ]),
              );
            },
          ),
        ),
      ]),
    );
  }

  Widget _skeleton() => Shimmer(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(children: const [
            SkeletonBox(height: 56, radius: 28),
            SizedBox(height: 12),
            SkeletonBox(height: 50, radius: 25),
            SizedBox(height: 22),
            SkeletonBox(height: 14),
            SizedBox(height: 8),
            SkeletonBox(height: 14),
            SizedBox(height: 8),
            SkeletonBox(height: 14),
          ]),
        ),
      );
}

class _EpisodeTile extends StatelessWidget {
  const _EpisodeTile({super.key, required this.episode, required this.onTap});
  final Episode episode;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final e = episode;
    return Pressable(
      onTap: onTap,
      scale: 0.97,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              width: 140,
              height: 80,
              child: Stack(fit: StackFit.expand, children: [
                NetImage(url: tmdbImage(e.stillPath, 'w300'), fallbackText: 'E${e.episodeNumber}'),
                Container(color: Colors.black26),
                const Center(child: Icon(Icons.play_circle_fill_rounded, size: 34, color: Colors.white)),
                if (e.watched)
                  Positioned(
                    top: 6,
                    right: 6,
                    child: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: const BoxDecoration(color: AppColors.success, shape: BoxShape.circle),
                      child: const Icon(Icons.check_rounded, size: 14, color: Colors.black),
                    ),
                  ),
              ]),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${e.episodeNumber}. ${e.name}',
                  maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
              if (e.runtime != null)
                Text('${e.runtime}m', style: const TextStyle(color: AppColors.textFaint, fontSize: 12)),
              const SizedBox(height: 4),
              Text(e.overview, maxLines: 2, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppColors.textMuted, fontSize: 12.5, height: 1.35)),
            ]),
          ),
        ]),
      ),
    );
  }
}
