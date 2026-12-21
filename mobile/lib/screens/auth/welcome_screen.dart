import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/theme.dart';
import '../../widgets/aurora.dart';
import '../../widgets/buttons.dart';
import '../../widgets/logo.dart';
import 'login_screen.dart';
import 'register_screen.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> with SingleTickerProviderStateMixin {
  late final _zoom = AnimationController(vsync: this, duration: const Duration(seconds: 20))..repeat(reverse: true);

  @override
  void dispose() {
    _zoom.dispose();
    super.dispose();
  }

  void _go(Widget screen) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(fit: StackFit.expand, children: [
        const AuroraBackground(intensity: 1.2),
        AnimatedBuilder(
          animation: _zoom,
          builder: (_, child) => Transform.scale(scale: 1.1 + 0.12 * _zoom.value, child: child),
          child: Opacity(
            opacity: 0.38,
            child: Image.asset('assets/images/movies.jpg', fit: BoxFit.cover),
          ),
        ),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0x6607070B), Color(0x9907070B), AppColors.bg],
              stops: [0, 0.45, 0.85],
            ),
          ),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Center(child: TbtLogo(size: 54)).animate().fadeIn(duration: 600.ms).slideY(begin: -0.3),
              const Spacer(),
              Text('YOUR PRIVATE\nCINEMA.', style: AppText.display(64))
                  .animate()
                  .fadeIn(delay: 200.ms, duration: 700.ms)
                  .slideX(begin: -0.15, curve: Curves.easeOutCubic),
              const SizedBox(height: 12),
              const Text(
                'Movies and series in one place. Invite-only. What you watch stays yours.',
                style: TextStyle(fontSize: 16, color: AppColors.textMuted, height: 1.45),
              ).animate().fadeIn(delay: 400.ms),
              const SizedBox(height: 24),
              const _Feature(icon: Icons.lock_person_rounded, text: 'Private history & searches, only you can see them')
                  .animate().fadeIn(delay: 500.ms).slideX(begin: 0.2),
              const _Feature(icon: Icons.pin_rounded, text: 'Optional PIN lock on your account')
                  .animate().fadeIn(delay: 600.ms).slideX(begin: 0.2),
              const _Feature(icon: Icons.verified_user_rounded, text: 'Every member is approved by an admin')
                  .animate().fadeIn(delay: 700.ms).slideX(begin: 0.2),
              const SizedBox(height: 28),
              GradientButton(
                label: 'Request access',
                icon: Icons.local_activity_rounded,
                onPressed: () => _go(const RegisterScreen()),
              ).animate().fadeIn(delay: 800.ms).slideY(begin: 0.4),
              const SizedBox(height: 12),
              GlassButton(
                label: 'I already have an account',
                onPressed: () => _go(const LoginScreen()),
              ).animate().fadeIn(delay: 900.ms).slideY(begin: 0.4),
            ]),
          ),
        ),
      ]),
    );
  }
}

class _Feature extends StatelessWidget {
  const _Feature({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              color: AppColors.pink.withValues(alpha: 0.15),
              border: Border.all(color: AppColors.pink.withValues(alpha: 0.35)),
            ),
            child: Icon(icon, size: 18, color: AppColors.pink),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 14))),
        ]),
      );
}
