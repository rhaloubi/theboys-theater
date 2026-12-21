import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../core/config.dart';
import '../core/theme.dart';
import '../models/models.dart';
import 'buttons.dart';
import 'shimmer.dart';

class NetImage extends StatelessWidget {
  const NetImage({super.key, required this.url, this.fit = BoxFit.cover, this.fallbackText, this.alignment = Alignment.center});
  final String? url;
  final BoxFit fit;
  final String? fallbackText;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    Widget fallback() => Container(
          color: AppColors.surface,
          alignment: Alignment.center,
          padding: const EdgeInsets.all(8),
          child: fallbackText == null
              ? const Icon(Icons.movie_creation_outlined, color: AppColors.textFaint)
              : Text(fallbackText!,
                  textAlign: TextAlign.center,
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.display(20, color: AppColors.textMuted)),
        );
    if (url == null) return fallback();
    return CachedNetworkImage(
      imageUrl: url!,
      fit: fit,
      alignment: alignment,
      fadeInDuration: const Duration(milliseconds: 350),
      placeholder: (_, _) => const Shimmer(child: SkeletonBox(radius: 0)),
      errorWidget: (_, _, _) => fallback(),
    );
  }
}

class PosterCard extends StatelessWidget {
  const PosterCard({super.key, required this.card, this.width = 120, this.onTap, this.heroTag, this.onLongPress});
  final TitleCard card;
  final double width;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final String? heroTag;

  @override
  Widget build(BuildContext context) {
    Widget img = ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: NetImage(url: tmdbImage(card.posterPath, 'w342'), fallbackText: card.title),
    );
    if (heroTag != null) img = Hero(tag: heroTag!, child: img);
    return Pressable(
      onTap: onTap,
      onLongPress: onLongPress,
      child: SizedBox(
        width: width,
        child: AspectRatio(
          aspectRatio: 2 / 3,
          child: Stack(fit: StackFit.expand, children: [
            DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 12, offset: Offset(0, 6))],
              ),
              child: img,
            ),
            if (card.voteAverage >= 7.5)
              Positioned(
                top: 6,
                left: 6,
                child: _Badge(icon: Icons.star_rounded, label: card.voteAverage.toStringAsFixed(1)),
              ),
            if (card.isTv)
              const Positioned(top: 6, right: 6, child: _Badge(label: 'SERIES')),
          ]),
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.label, this.icon});
  final String label;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
        decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.65), borderRadius: BorderRadius.circular(8)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) Icon(icon, size: 12, color: AppColors.gold),
          if (icon != null) const SizedBox(width: 2),
          Text(label, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 0.5)),
        ]),
      );
}

class SectionHeader extends StatelessWidget {
  const SectionHeader({super.key, required this.title, this.onSeeAll, this.icon});
  final String title;
  final VoidCallback? onSeeAll;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 12, 12),
      child: Row(children: [
        Container(
          width: 4,
          height: 20,
          decoration: BoxDecoration(gradient: AppColors.brand, borderRadius: BorderRadius.circular(2)),
        ),
        const SizedBox(width: 10),
        if (icon != null) ...[Icon(icon, size: 18, color: AppColors.textMuted), const SizedBox(width: 6)],
        Expanded(
          child: Text(title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700, letterSpacing: -0.2)),
        ),
        if (onSeeAll != null)
          TextButton(
            onPressed: onSeeAll,
            style: TextButton.styleFrom(foregroundColor: AppColors.textMuted),
            child: const Row(children: [Text('See all'), Icon(Icons.chevron_right_rounded, size: 20)]),
          ),
      ]),
    );
  }
}

class PosterRow extends StatelessWidget {
  const PosterRow({
    super.key,
    required this.title,
    required this.items,
    required this.rowId,
    required this.onOpen,
    this.onSeeAll,
    this.icon,
    this.posterWidth = 124,
  });

  final String title;
  final String rowId;
  final List<TitleCard> items;
  final void Function(TitleCard card, String heroTag) onOpen;
  final VoidCallback? onSeeAll;
  final IconData? icon;
  final double posterWidth;

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SectionHeader(title: title, onSeeAll: onSeeAll, icon: icon),
      SizedBox(
        height: posterWidth * 1.5 + 8,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          physics: const BouncingScrollPhysics(),
          itemCount: items.length,
          separatorBuilder: (_, _) => const SizedBox(width: 12),
          itemBuilder: (context, i) {
            final card = items[i];
            final tag = 'p-$rowId-${card.key}';
            return PosterCard(card: card, width: posterWidth, heroTag: tag, onTap: () => onOpen(card, tag))
                .animate()
                .fadeIn(duration: 400.ms, delay: (40 * i.clamp(0, 8)).ms)
                .slideX(begin: 0.15, curve: Curves.easeOutCubic);
          },
        ),
      ),
    ]);
  }
}

/// Wide landscape card used for "Continue watching".
class ContinueCard extends StatelessWidget {
  const ContinueCard({super.key, required this.item, this.onTap, this.onLongPress});
  final LibraryItem item;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      onLongPress: onLongPress,
      child: SizedBox(
        width: 250,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          AspectRatio(
            aspectRatio: 16 / 9,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Stack(fit: StackFit.expand, children: [
                NetImage(url: tmdbImage(item.backdropPath ?? item.posterPath, 'w500'), fallbackText: item.title),
                const DecoratedBox(decoration: BoxDecoration(gradient: AppColors.bottomFade)),
                Center(
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.black.withValues(alpha: 0.45),
                      border: Border.all(color: Colors.white70, width: 1.5),
                    ),
                    child: const Icon(Icons.play_arrow_rounded, size: 30),
                  ),
                ),
                if (item.episodeLabel != null)
                  Positioned(
                    left: 10,
                    bottom: 8,
                    right: 10,
                    child: Text('S${item.seasonNumber} · E${item.episodeNumber}',
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
                  ),
              ]),
            ),
          ),
          const SizedBox(height: 8),
          Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
        ]),
      ),
    );
  }
}

class PosterGrid extends StatelessWidget {
  const PosterGrid({super.key, required this.items, required this.onOpen, this.prefix = 'g', this.controller, this.footer, this.padding});
  final List<TitleCard> items;
  final void Function(TitleCard card, String heroTag) onOpen;
  final String prefix;
  final ScrollController? controller;
  final Widget? footer;
  final EdgeInsets? padding;

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      controller: controller,
      physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
      slivers: [
        SliverPadding(
          padding: padding ?? const EdgeInsets.fromLTRB(16, 8, 16, 16),
          sliver: SliverGrid(
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 140,
              childAspectRatio: 2 / 3,
              mainAxisSpacing: 14,
              crossAxisSpacing: 12,
            ),
            delegate: SliverChildBuilderDelegate(
              (context, i) {
                final c = items[i];
                final tag = '$prefix-${c.key}';
                return PosterCard(card: c, width: double.infinity, heroTag: tag, onTap: () => onOpen(c, tag))
                    .animate()
                    .fadeIn(duration: 350.ms, delay: (25 * (i % 12)).ms)
                    .scaleXY(begin: 0.92, curve: Curves.easeOutBack);
              },
              childCount: items.length,
            ),
          ),
        ),
        if (footer != null) SliverToBoxAdapter(child: footer),
        const SliverToBoxAdapter(child: SizedBox(height: 120)),
      ],
    );
  }
}
