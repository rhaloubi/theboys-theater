import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  static const bg = Color(0xFF07070B);
  static const surface = Color(0xFF12121A);
  static const surfaceHigh = Color(0xFF1C1C27);
  static const stroke = Color(0x1AFFFFFF);
  static const text = Colors.white;
  static const textMuted = Color(0xFFA9A9B8);
  static const textFaint = Color(0xFF6E6E80);

  static const red = Color(0xFFE50914);
  static const pink = Color(0xFFFF2E63);
  static const orange = Color(0xFFFF8A3D);
  static const violet = Color(0xFF7B2FF7);
  static const blue = Color(0xFF2F80FF);
  static const success = Color(0xFF3DDC84);
  static const warning = Color(0xFFFFB020);
  static const gold = Color(0xFFF5C518);

  static const brand = LinearGradient(
    colors: [red, pink, orange],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const bottomFade = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Colors.transparent, Color(0x9907070B), bg],
    stops: [0.0, 0.6, 1.0],
  );
}

class AppText {
  /// Cinematic condensed display face for titles.
  static TextStyle display(double size, {Color color = Colors.white}) =>
      GoogleFonts.bebasNeue(
        fontSize: size,
        color: color,
        letterSpacing: 1.2,
        height: 0.95,
      );
}

class AppTheme {
  static ThemeData dark() {
    final base = ThemeData(brightness: Brightness.dark, useMaterial3: true);
    final text = GoogleFonts.outfitTextTheme(base.textTheme).apply(
      bodyColor: AppColors.text,
      displayColor: AppColors.text,
    );
    return base.copyWith(
      scaffoldBackgroundColor: AppColors.bg,
      canvasColor: AppColors.bg,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.pink,
        secondary: AppColors.orange,
        surface: AppColors.surface,
        onPrimary: Colors.white,
        error: AppColors.pink,
      ),
      textTheme: text,
      iconTheme: const IconThemeData(color: Colors.white),
      dividerColor: AppColors.stroke,
      progressIndicatorTheme:
          const ProgressIndicatorThemeData(color: AppColors.pink),
      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: AppColors.pink,
        selectionColor: Color(0x55FF2E63),
        selectionHandleColor: AppColors.pink,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.surfaceHigh,
        contentTextStyle: text.bodyMedium,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.surface,
        showDragHandle: true,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(builders: {
        TargetPlatform.android: ZoomPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      }),
    );
  }
}
