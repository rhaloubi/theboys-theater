import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../../core/nav.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../state/library_controller.dart';
import '../../widgets/posters.dart';
import '../../widgets/states.dart';

class MyListScreen extends StatefulWidget {
  const MyListScreen({super.key});

  @override
  State<MyListScreen> createState() => _MyListScreenState();
}

class _MyListScreenState extends State<MyListScreen> {
  @override
  void initState() {
    super.initState();
    final lib = context.read<LibraryController>();
    if (!lib.loaded) lib.refresh().catchError((_) {});
  }

  Future<void> _remove(TitleCard c) async {
    final lib = context.read<LibraryController>();
    try {
      await lib.toggle(c);
      if (mounted) showToast(context, 'Removed "${c.title}"');
    } catch (_) {
      if (mounted) showToast(context, "Couldn't update My List", icon: Icons.error_outline);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lib = context.watch<LibraryController>();
    final top = MediaQuery.paddingOf(context).top;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SizedBox(height: top + 12),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text('MY LIST', style: AppText.display(40)),
          const SizedBox(width: 10),
          if (lib.items.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text('${lib.items.length} titles', style: const TextStyle(color: AppColors.textMuted)),
            ),
        ]).animate().fadeIn().slideX(begin: -0.1),
      ),
      const Padding(
        padding: EdgeInsets.fromLTRB(20, 2, 20, 8),
        child: Text('Long-press a poster to remove it.', style: TextStyle(color: AppColors.textFaint, fontSize: 12)),
      ),
      Expanded(
        child: !lib.loaded && lib.loading
            ? const Center(child: CircularProgressIndicator())
            : lib.items.isEmpty
                ? const EmptyState(
                    icon: Icons.bookmark_add_outlined,
                    title: 'Your list is empty',
                    message: 'Tap + on any title to save it here for later.',
                  )
                : RefreshIndicator(
                    onRefresh: lib.refresh,
                    child: CustomScrollView(
                      physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
                      slivers: [
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
                          sliver: SliverGrid(
                            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                                maxCrossAxisExtent: 140, childAspectRatio: 2 / 3, mainAxisSpacing: 14, crossAxisSpacing: 12),
                            delegate: SliverChildBuilderDelegate(
                              (context, i) {
                                final c = lib.items[i];
                                final tag = 'list-${c.key}';
                                return PosterCard(
                                  key: ValueKey(c.key),
                                  card: c,
                                  width: double.infinity,
                                  heroTag: tag,
                                  onTap: () => openTitle(context, c, heroTag: tag),
                                  onLongPress: () => _remove(c),
                                ).animate().fadeIn(delay: (25 * (i % 12)).ms).scaleXY(begin: 0.9, curve: Curves.easeOutBack);
                              },
                              childCount: lib.items.length,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
      ),
    ]);
  }
}
