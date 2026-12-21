import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../core/theme.dart';
import '../../state/auth_controller.dart';
import '../../widgets/aurora.dart';
import '../../widgets/buttons.dart';
import '../../widgets/fields.dart';
import 'pin_pad.dart';

/// Asks for the account password (needed to set / remove a PIN).
Future<String?> askPassword(BuildContext context, {required String title, required String message}) {
  final ctrl = TextEditingController();
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(message, style: const TextStyle(color: AppColors.textMuted)),
        const SizedBox(height: 16),
        AppTextField(
          controller: ctrl,
          label: 'Password',
          icon: Icons.lock_rounded,
          obscure: true,
          onSubmitted: (v) => Navigator.pop(ctx, v),
        ),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: AppColors.pink),
          onPressed: () => Navigator.pop(ctx, ctrl.text),
          child: const Text('Continue'),
        ),
      ],
    ),
  ).whenComplete(ctrl.dispose);
}

class PinSetupScreen extends StatefulWidget {
  const PinSetupScreen({super.key, required this.password});
  final String password;

  @override
  State<PinSetupScreen> createState() => _PinSetupScreenState();
}

class _PinSetupScreenState extends State<PinSetupScreen> {
  String? _first;

  Future<String?> _onPin(String pin) async {
    if (_first == null) {
      setState(() => _first = pin);
      return null;
    }
    if (pin != _first) {
      setState(() => _first = null);
      return "PINs didn't match. Start again.";
    }
    try {
      await context.read<AuthController>().setPin(pin, widget.password);
      if (mounted) Navigator.of(context).pop(true);
      return null;
    } on ApiException catch (e) {
      setState(() => _first = null);
      return e.message;
    }
  }

  @override
  Widget build(BuildContext context) {
    final confirming = _first != null;
    return Scaffold(
      body: AuroraBackground(
        intensity: 0.7,
        child: SafeArea(
          child: Column(children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: CircleIconButton(icon: Icons.close_rounded, onTap: () => Navigator.of(context).pop()),
              ),
            ),
            const Spacer(),
            ShaderMask(
              shaderCallback: (r) => AppColors.brand.createShader(r),
              child: const Icon(Icons.shield_moon_rounded, size: 64, color: Colors.white),
            ).animate().scaleXY(begin: 0.5, curve: Curves.easeOutBack, duration: 500.ms),
            const SizedBox(height: 16),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: Text(
                confirming ? 'Confirm your PIN' : 'Choose a 4-digit PIN',
                key: ValueKey(confirming),
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(height: 6),
            const Text('Required every time the app opens, on every device.',
                style: TextStyle(color: AppColors.textMuted)),
            const SizedBox(height: 28),
            PinPad(onCompleted: _onPin),
            const Spacer(),
          ]),
        ),
      ),
    );
  }
}
