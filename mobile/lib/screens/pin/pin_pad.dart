import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/theme.dart';
import '../../widgets/buttons.dart';

/// 4-digit keypad. [onCompleted] returns an error message, or null on success.
class PinPad extends StatefulWidget {
  const PinPad({super.key, required this.onCompleted, this.length = 4});
  final Future<String?> Function(String pin) onCompleted;
  final int length;

  @override
  State<PinPad> createState() => PinPadState();
}

class PinPadState extends State<PinPad> {
  String _pin = '';
  String? _error;
  bool _busy = false;
  int _shakes = 0;

  void reset() => setState(() {
        _pin = '';
        _error = null;
      });

  Future<void> _press(String d) async {
    if (_busy || _pin.length >= widget.length) return;
    HapticFeedback.lightImpact();
    setState(() {
      _pin += d;
      _error = null;
    });
    if (_pin.length == widget.length) {
      setState(() => _busy = true);
      final err = await widget.onCompleted(_pin);
      if (!mounted) return;
      setState(() {
        _busy = false;
        _pin = '';
        if (err != null) {
          _error = err;
          _shakes++;
          HapticFeedback.heavyImpact();
        }
      });
    }
  }

  void _back() {
    if (_busy || _pin.isEmpty) return;
    HapticFeedback.selectionClick();
    setState(() => _pin = _pin.substring(0, _pin.length - 1));
  }

  @override
  Widget build(BuildContext context) {
    final dots = Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(widget.length, (i) {
        final filled = i < _pin.length;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutBack,
          margin: const EdgeInsets.symmetric(horizontal: 10),
          width: filled ? 20 : 16,
          height: filled ? 20 : 16,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: filled ? AppColors.brand : null,
            border: filled ? null : Border.all(color: Colors.white38, width: 1.5),
            boxShadow: filled ? [BoxShadow(color: AppColors.pink.withValues(alpha: 0.6), blurRadius: 12)] : null,
          ),
        );
      }),
    );

    return Column(mainAxisSize: MainAxisSize.min, children: [
      Animate(
        key: ValueKey(_shakes),
        effects: _shakes > 0 ? [ShakeEffect(duration: 450.ms, hz: 5, offset: const Offset(14, 0))] : const [],
        child: SizedBox(height: 28, child: Center(child: _busy ? const _Busy() : dots)),
      ),
      const SizedBox(height: 14),
      SizedBox(
        height: 22,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: Text(_error ?? '', key: ValueKey(_error), style: const TextStyle(color: Color(0xFFFF7A9A))),
        ),
      ),
      const SizedBox(height: 18),
      for (final row in const [['1', '2', '3'], ['4', '5', '6'], ['7', '8', '9'], ['', '0', '<']])
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: row.map((k) {
              if (k.isEmpty) return const SizedBox(width: 96);
              if (k == '<') {
                return SizedBox(
                  width: 96,
                  child: IconButton(
                    onPressed: _back,
                    icon: const Icon(Icons.backspace_outlined, color: AppColors.textMuted),
                  ),
                );
              }
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Pressable(
                  onTap: () => _press(k),
                  scale: 0.88,
                  child: Container(
                    width: 72,
                    height: 72,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.06),
                      border: Border.all(color: AppColors.stroke),
                    ),
                    child: Text(k, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w500)),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
    ]);
  }
}

class _Busy extends StatelessWidget {
  const _Busy();
  @override
  Widget build(BuildContext context) =>
      const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4));
}
