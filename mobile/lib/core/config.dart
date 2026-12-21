/// Build-time configuration.
///
/// Point the app at your backend with:
///   flutter run --dart-define=API_BASE_URL=https://your-domain.com
/// Android emulator talking to a local `npm run dev`:
///   flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000
class AppConfig {
  static const apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://theboys-theater.vercel.app',
  );

  static String get mobileApi => '$apiBaseUrl/api/v1/mobile';

  static const tmdbImageBase = 'https://image.tmdb.org/t/p';

  /// Lock the app again if it stayed in the background this long.
  static const autoLockAfter = Duration(seconds: 30);
}

String? tmdbImage(String? path, [String size = 'w342']) =>
    (path == null || path.isEmpty) ? null : '${AppConfig.tmdbImageBase}/$size$path';
