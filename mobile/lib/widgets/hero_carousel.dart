import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../core/config.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../state/library_controller.dart';
import 'buttons.dart';
import 'posters.dart';
import 'states.dart';

class HeroCarousel extends StatefulWidget {
  const HeroCarousel({super.key, required this.items, required this.onPlay, required this.onInfo});
  final List<TitleCard> items;
  final void Function(TitleCard) onPlay;
  final void Function(TitleCard, String heroTag) onInfo;

  @override
  State<HeroCarousel> createState() => _HeroCarouselState();
}

class _HeroCarouselState extends State<HeroCarousel> with SingleTickerProviderStateMixin {
  final _page = PageController();
  late final _kenBurns = AnimationController(vsync: this, duration: const Duration(seconds: 7))..forward();
  Timer? _timer;
  int _index = 0;

  @override
  void initState() {
    super.initState();
    _schedule();
  }

  void _schedule() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 7), (_) {
      if (!mounted || !_page.hasClients || widget.items.length < 2) return;
      final next = (_index + 1) % widget.items.length;
      _page.animateToPage(next, duration: const Duration(milliseconds: 900), curve: Curves.easeInOutCubic);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _kenBurns.dispose();
    _page.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final h = MediaQuery.sizeOf(context).height * 0.66;
    final items = widget.items;
    return SizedBox(
      height: h,
      child: Stack(children: [
        PageView.builder(
          controller: _page,
          itemCount: items.length,
          onPageChanged: (i) {
            setState(() => _index = i);
            _kenBurns.forward(from: 0);
            _schedule();
          },
          itemBuilder: (context, i) => AnimatedBuilder(
            animation: Listenable.merge([_page, _kenBurns]),
            builder: (context, _) {
              double offset = 0;
              if (_page.hasClients && _page.position.haveDimensions) {
                offset = (_page.page ?? 0) - i;
              }
              final zoom = i == _index ? 1.0 + 0.08 * _kenBurns.value : 1.0;
              return ClipRect(
                child: Transform.translate(
                  offset: Offset(offset * MediaQuery.sizeOf(context).width * 0.35, 0),
                  child: Transform.scale(
                    scale: zoom,
                    child: NetImage(url: tmdbImage(items[i].backdropPath, 'w1280'), alignment: Alignment.topCenter),
                  ),
                ),
              );
            },
          ),
        ),
        // Cinematic gradients.
        const IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xAA07070B), Colors.transparent, Color(0x8807070B), AppColors.bg],
                stops: [0, 0.3, 0.7, 1],
              ),
            ),
            child: SizedBox.expand(),
          ),
        ),
        Positioned(
          left: 20,
          right: 20,
          bottom: 8,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 500),
            child: _HeroInfo(
              key: ValueKey(items[_index].key),
              card: items[_index],
              onPlay: () => widget.onPlay(items[_index]),
              onInfo: () => widget.onInfo(items[_index], 'hero-${items[_index].key}'),
            ),
          ),
        ),
        Positioned(
          right: 20,
          top: h * 0.5,
          child: Column(
            children: List.generate(items.length, (i) {
              final active = i == _index;
              return AnimatedContainer(
                duration: const Duration(milliseconds: 350),
                margin: const EdgeInsets.symmetric(vertical: 3),
                width: 4,
                height: active ? 22 : 6,
                decoration: BoxDecoration(
                  gradient: active ? AppColors.brand : null,
                  color: active ? null : Colors.white30,
                  borderRadius: BorderRadius.circular(2),
                ),
              );
            }),
          ),
        ),
      ]),
    );
  }
}

class _HeroInfo extends StatelessWidget {
  const _HeroInfo({super.key, required this.card, required this.onPlay, required this.onInfo});
  final TitleCard card;
  final VoidCallback onPlay;
  final VoidCallback onInfo;

  @override
  Widget build(BuildContext context) {
    final lib = context.watch<LibraryController>();
    final inList = lib.contains(card);
    final meta = [
      if (card.isTv) 'Series' else 'Film',
      ?card.year,
      if (card.voteAverage > 0) '★ ${card.voteAverage.toStringAsFixed(1)}',
    ];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(gradient: AppColors.brand, borderRadius: BorderRadius.circular(20)),
        child: const Text('TRENDING TODAY', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1.4)),
      ).animate().fadeIn(duration: 300.ms).slideX(begin: -0.2),
      const SizedBox(height: 12),
      Text(card.title.toUpperCase(), maxLines: 2, overflow: TextOverflow.ellipsis, style: AppText.display(52))
          .animate()
          .fadeIn(duration: 500.ms, delay: 80.ms)
          .slideY(begin: 0.25, curve: Curves.easeOutCubic),
      const SizedBox(height: 8),
      Text(meta.join('   •   '), style: const TextStyle(color: AppColors.textMuted, fontWeight: FontWeight.w600))
          .animate()
          .fadeIn(delay: 160.ms),
      const SizedBox(height: 18),
      Row(children: [
        Expanded(child: GradientButton(label: 'Play', icon: Icons.play_arrow_rounded, height: 50, onPressed: onPlay)),
        const SizedBox(width: 10),
        CircleIconButton(
          size: 50,
          icon: inList ? Icons.check_rounded : Icons.add_rounded,
          onTap: () async {
            try {
              final added = await lib.toggle(card);
              if (context.mounted) showToast(context, added ? 'Added to My List' : 'Removed from My List');
            } catch (_) {
              if (context.mounted) showToast(context, "Couldn't update My List", icon: Icons.error_outline);
            }
          },
        ),
        const SizedBox(width: 10),
        CircleIconButton(size: 50, icon: Icons.info_outline_rounded, onTap: onInfo),
      ]).animate().fadeIn(delay: 220.ms).slideY(begin: 0.3),
    ]);
  }
}
