import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../core/theme.dart';
import '../../state/auth_controller.dart';
import '../../widgets/aurora.dart';
import '../../widgets/buttons.dart';
import '../../widgets/fields.dart';
import 'login_screen.dart';

/// Shown after requesting access (or signing in before approval).
/// The credentials are only kept in memory, to re-check status with one tap.
class PendingScreen extends StatefulWidget {
  const PendingScreen({super.key, required this.email, required this.password, this.justRegistered = false});
  final String email;
  final String password;
  final bool justRegistered;

  @override
  State<PendingScreen> createState() => _PendingScreenState();
}

class _PendingScreenState extends State<PendingScreen> with SingleTickerProviderStateMixin {
  late final _spin = AnimationController(vsync: this, duration: const Duration(seconds: 6))..repeat();
  bool _checking = false;
  String? _message;
  IconData _icon = Icons.hourglass_top_rounded;
  Color _color = AppColors.warning;

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  Future<void> _check() async {
    setState(() {
      _checking = true;
      _message = null;
    });
    try {
      final outcome = await context.read<AuthController>().login(widget.email, widget.password);
      if (!mounted) return;
      setState(() {
        switch (outcome) {
          case LoginOutcome.success:
            break;
          case LoginOutcome.pending:
            _message = 'Still waiting. The admin has not reviewed your request yet.';
            _icon = Icons.hourglass_top_rounded;
            _color = AppColors.warning;
          case LoginOutcome.rejected:
            _message = 'Your request was declined.';
            _icon = Icons.block_rounded;
            _color = AppColors.pink;
          case LoginOutcome.suspended:
            _message = 'This account is suspended.';
            _icon = Icons.block_rounded;
            _color = AppColors.pink;
        }
      });
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _message = e.message;
          _icon = Icons.error_outline_rounded;
          _color = AppColors.pink;
        });
      }
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AuroraBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(children: [
              const Spacer(),
              SizedBox(
                width: 180,
                height: 180,
                child: Stack(alignment: Alignment.center, children: [
                  for (var i = 0; i < 3; i++)
                    Container(
                      width: 180,
                      height: 180,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.pink.withValues(alpha: 0.5), width: 1.5),
                      ),
                    )
                        .animate(onPlay: (c) => c.repeat())
                        .scaleXY(begin: 0.4, end: 1.0, duration: 2400.ms, delay: (i * 800).ms, curve: Curves.easeOut)
                        .fadeOut(duration: 2400.ms, delay: (i * 800).ms),
                  AnimatedBuilder(
                    animation: _spin,
                    builder: (_, child) => Transform.rotate(
                      angle: Curves.easeInOutCubic.transform((_spin.value * 2) % 1) * math.pi,
                      child: child,
                    ),
                    child: ShaderMask(
                      shaderCallback: (r) => AppColors.brand.createShader(r),
                      child: const Icon(Icons.hourglass_bottom_rounded, size: 72, color: Colors.white),
                    ),
                  ),
                ]),
              ),
              const SizedBox(height: 32),
              Text(widget.justRegistered ? 'REQUEST SENT!' : 'ALMOST THERE', style: AppText.display(48))
                  .animate()
                  .fadeIn()
                  .slideY(begin: 0.3),
              const SizedBox(height: 12),
              Text(
                'Your account is waiting for an admin to approve it. '
                "Once you're approved, sign in with ${widget.email}.",
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.textMuted, fontSize: 15, height: 1.5),
              ).animate().fadeIn(delay: 150.ms),
              const SizedBox(height: 24),
              NoticeBanner(message: _message, icon: _icon, color: _color),
              const Spacer(),
              GradientButton(label: 'Check status', icon: Icons.refresh_rounded, loading: _checking, onPressed: _check),
              const SizedBox(height: 12),
              GlassButton(
                label: 'Back to sign in',
                onPressed: () => Navigator.of(context).pushReplacement(
                  MaterialPageRoute(builder: (_) => LoginScreen(initialEmail: widget.email)),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
