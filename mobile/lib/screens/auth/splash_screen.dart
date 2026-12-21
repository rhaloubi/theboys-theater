import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../state/auth_controller.dart';
import '../../widgets/aurora.dart';
import '../../widgets/buttons.dart';
import '../../widgets/logo.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    final offline = auth.status == AuthStatus.offline;
    return Scaffold(
      body: AuroraBackground(
        child: SafeArea(
          child: Center(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const TbtLogo(size: 96)
                  .animate()
                  .fadeIn(duration: 700.ms)
                  .scaleXY(begin: 0.6, curve: Curves.easeOutBack, duration: 900.ms)
                  .then()
                  .shimmer(duration: 1400.ms, color: Colors.white54),
              const SizedBox(height: 40),
              if (!offline)
                SizedBox(
                  width: 120,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: const LinearProgressIndicator(minHeight: 3, backgroundColor: AppColors.surface),
                  ),
                ).animate().fadeIn(delay: 600.ms)
              else
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 40),
                  child: Column(children: [
                    const Text("Can't reach the theater.",
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 6),
                    const Text('Check your connection and try again.',
                        textAlign: TextAlign.center, style: TextStyle(color: AppColors.textMuted)),
                    const SizedBox(height: 24),
                    GradientButton(label: 'Retry', icon: Icons.refresh_rounded, onPressed: auth.retryBoot, expand: false),
                  ]),
                ).animate().fadeIn().slideY(begin: 0.2),
            ]),
          ),
        ),
      ),
    );
  }
}
