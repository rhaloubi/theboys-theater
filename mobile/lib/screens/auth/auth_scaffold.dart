import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/theme.dart';
import '../../widgets/aurora.dart';
import '../../widgets/buttons.dart';
import '../../widgets/logo.dart';

/// Shared layout for sign-in / request-access.
class AuthScaffold extends StatelessWidget {
  const AuthScaffold({super.key, required this.title, required this.subtitle, required this.children});
  final String title;
  final String subtitle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AuroraBackground(
        intensity: 0.8,
        child: SafeArea(
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Row(children: [
                if (Navigator.of(context).canPop())
                  CircleIconButton(icon: Icons.arrow_back_rounded, onTap: () => Navigator.of(context).pop()),
                const Spacer(),
                const TbtLogo(size: 30, showWordmark: false),
                const Spacer(),
                const SizedBox(width: 44),
              ]),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 32, 24, 32),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title.toUpperCase(), style: AppText.display(46))
                      .animate()
                      .fadeIn(duration: 500.ms)
                      .slideY(begin: 0.3, curve: Curves.easeOutCubic),
                  const SizedBox(height: 6),
                  Text(subtitle, style: const TextStyle(color: AppColors.textMuted, fontSize: 15, height: 1.4))
                      .animate()
                      .fadeIn(delay: 120.ms),
                  const SizedBox(height: 28),
                  ...children.indexed.map((e) => e.$2
                      .animate()
                      .fadeIn(delay: (180 + e.$1 * 60).ms, duration: 400.ms)
                      .slideY(begin: 0.2, curve: Curves.easeOutCubic)),
                ]),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

String? validateEmail(String? v) {
  final s = v?.trim() ?? '';
  if (s.isEmpty) return 'Enter your email';
  if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(s)) return "That email doesn't look right";
  return null;
}
