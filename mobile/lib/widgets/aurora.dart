import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme.dart';

/// Slow-moving glowing colour blobs behind auth / lock screens.
class AuroraBackground extends StatefulWidget {
  const AuroraBackground({super.key, this.child, this.intensity = 1});
  final Widget? child;
  final double intensity;

  @override
  State<AuroraBackground> createState() => _AuroraBackgroundState();
}

class _AuroraBackgroundState extends State<AuroraBackground>
    with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(seconds: 22))
    ..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(fit: StackFit.expand, children: [
      const ColoredBox(color: AppColors.bg),
      RepaintBoundary(
        child: AnimatedBuilder(
          animation: _c,
          builder: (_, _) => CustomPaint(painter: _AuroraPainter(_c.value, widget.intensity)),
        ),
      ),
      ?widget.child,
    ]);
  }
}

class _AuroraPainter extends CustomPainter {
  _AuroraPainter(this.t, this.intensity);
  final double t;
  final double intensity;

  static const _blobs = [
    (AppColors.red, 0.0, 0.55),
    (AppColors.violet, 2.1, 0.5),
    (AppColors.orange, 4.2, 0.42),
    (AppColors.pink, 1.2, 0.38),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final a = t * 2 * math.pi;
    for (final (color, phase, radius) in _blobs) {
      final cx = size.width * (0.5 + 0.38 * math.sin(a + phase));
      final cy = size.height * (0.42 + 0.32 * math.cos(a * 0.8 + phase * 1.3));
      final r = size.longestSide * radius;
      final paint = Paint()
        ..shader = RadialGradient(colors: [
          color.withValues(alpha: 0.32 * intensity),
          color.withValues(alpha: 0),
        ]).createShader(Rect.fromCircle(center: Offset(cx, cy), radius: r));
      canvas.drawCircle(Offset(cx, cy), r, paint);
    }
  }

  @override
  bool shouldRepaint(_AuroraPainter old) => old.t != t;
}
