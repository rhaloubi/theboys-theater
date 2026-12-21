import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../core/theme.dart';
import '../../state/auth_controller.dart';
import '../../widgets/aurora.dart';
import '../../widgets/logo.dart';
import 'pin_pad.dart';

/// Full-screen overlay shown above everything while the account is PIN-locked.
class PinLockScreen extends StatelessWidget {
  const PinLockScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    final account = auth.account;
    return Material(
      color: AppColors.bg,
      child: AuroraBackground(
        intensity: 0.7,
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                if (account != null)
                  Avatar(initial: account.initial, color: account.avatarColor, size: 76, ring: true)
                      .animate()
                      .scaleXY(begin: 0.6, curve: Curves.easeOutBack, duration: 500.ms),
                const SizedBox(height: 16),
                Text('Hi, ${account?.displayName ?? 'there'}',
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                const Text('Enter your PIN to unlock', style: TextStyle(color: AppColors.textMuted)),
                const SizedBox(height: 28),
                PinPad(onCompleted: (pin) async {
                  try {
                    await auth.verifyPin(pin);
                    return null;
                  } on ApiException catch (e) {
                    return e.message;
                  }
                }),
                const SizedBox(height: 12),
                TextButton.icon(
                  onPressed: auth.logout,
                  icon: const Icon(Icons.logout_rounded, size: 18),
                  label: const Text('Forgot PIN? Sign out'),
                  style: TextButton.styleFrom(foregroundColor: AppColors.textMuted),
                ),
              ]).animate().fadeIn(duration: 300.ms),
            ),
          ),
        ),
      ),
    );
  }
}
