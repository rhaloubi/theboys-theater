import 'package:flutter/material.dart';

import '../core/theme.dart';

class TbtLogo extends StatelessWidget {
  const TbtLogo({super.key, this.size = 64, this.showWordmark = true});
  final double size;
  final bool showWordmark;

  @override
  Widget build(BuildContext context) {
    return Column(mainAxisSize: MainAxisSize.min, children: [
      ShaderMask(
        shaderCallback: (r) => AppColors.brand.createShader(r),
        child: Text('TBT', style: AppText.display(size).copyWith(letterSpacing: size * 0.08)),
      ),
      if (showWordmark) ...[
        SizedBox(height: size * 0.08),
        Text(
          'THE BOYS THEATER',
          style: TextStyle(
            fontSize: (size * 0.17).clamp(9, 16),
            letterSpacing: size * 0.06,
            fontWeight: FontWeight.w600,
            color: AppColors.textMuted,
          ),
        ),
      ],
    ]);
  }
}

class Avatar extends StatelessWidget {
  const Avatar({super.key, required this.initial, required this.color, this.size = 40, this.ring = false});
  final String initial;
  final String color;
  final double size;
  final bool ring;

  static Color parse(String hex) {
    final v = int.tryParse(hex.replaceFirst('#', ''), radix: 16) ?? 0xE50914;
    return Color(0xFF000000 | v);
  }

  @override
  Widget build(BuildContext context) {
    final c = parse(color);
    final inner = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [c, Color.lerp(c, Colors.black, 0.45)!],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Text(initial,
          style: TextStyle(fontSize: size * 0.42, fontWeight: FontWeight.w800, color: Colors.white)),
    );
    if (!ring) return inner;
    return Container(
      padding: EdgeInsets.all(size * 0.05),
      decoration: const BoxDecoration(shape: BoxShape.circle, gradient: AppColors.brand),
      child: Container(
        padding: EdgeInsets.all(size * 0.04),
        decoration: const BoxDecoration(shape: BoxShape.circle, color: AppColors.bg),
        child: inner,
      ),
    );
  }
}
