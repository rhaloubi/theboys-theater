import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme.dart';
import '../../widgets/glass.dart';
import '../home/home_screen.dart';
import '../mylist/my_list_screen.dart';
import '../profile/profile_screen.dart';
import '../search/search_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _tab = 0;
  final _visited = <int>{0};

  static const _tabs = [
    (Icons.home_rounded, Icons.home_outlined, 'Home'),
    (Icons.search_rounded, Icons.search_rounded, 'Search'),
    (Icons.bookmark_rounded, Icons.bookmark_border_rounded, 'My List'),
    (Icons.person_rounded, Icons.person_outline_rounded, 'Me'),
  ];

  Widget _page(int i) => switch (i) {
        0 => const HomeScreen(),
        1 => const SearchScreen(),
        2 => const MyListScreen(),
        _ => const ProfileScreen(),
      };

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Scaffold(
      extendBody: true,
      body: IndexedStack(
        index: _tab,
        // Tabs are built lazily the first time they're opened.
        children: List.generate(_tabs.length, (i) => _visited.contains(i) ? _page(i) : const SizedBox()),
      ),
      bottomNavigationBar: Padding(
        padding: EdgeInsets.fromLTRB(20, 0, 20, bottom > 0 ? bottom : 14),
        child: Glass(
          radius: 28,
          opacity: 0.09,
          blur: 24,
          child: SizedBox(
            height: 64,
            child: LayoutBuilder(builder: (context, c) {
              final w = c.maxWidth / _tabs.length;
              return Stack(children: [
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 380),
                  curve: Curves.easeOutBack,
                  left: w * _tab + 8,
                  top: 8,
                  width: w - 16,
                  height: 48,
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: AppColors.brand,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [BoxShadow(color: AppColors.pink.withValues(alpha: 0.5), blurRadius: 18)],
                    ),
                  ),
                ),
                Row(
                  children: List.generate(_tabs.length, (i) {
                    final (on, off, label) = _tabs[i];
                    final active = i == _tab;
                    return Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() {
                            _tab = i;
                            _visited.add(i);
                          });
                        },
                        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                          AnimatedScale(
                            scale: active ? 1.1 : 1,
                            duration: const Duration(milliseconds: 250),
                            child: Icon(active ? on : off, color: active ? Colors.white : AppColors.textMuted),
                          ),
                          const SizedBox(height: 2),
                          Text(label,
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                                color: active ? Colors.white : AppColors.textMuted,
                              )),
                        ]),
                      ),
                    );
                  }),
                ),
              ]);
            }),
          ),
        ),
      ),
    );
  }
}
