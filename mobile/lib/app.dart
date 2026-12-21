import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/config.dart';
import 'core/theme.dart';
import 'screens/auth/splash_screen.dart';
import 'screens/auth/welcome_screen.dart';
import 'screens/pin/pin_lock_screen.dart';
import 'screens/shell/main_shell.dart';
import 'state/auth_controller.dart';
import 'state/library_controller.dart';

class TbtApp extends StatefulWidget {
  const TbtApp({super.key});

  @override
  State<TbtApp> createState() => _TbtAppState();
}

class _TbtAppState extends State<TbtApp> {
  final _navigatorKey = GlobalKey<NavigatorState>();
  late final AuthController _auth = context.read<AuthController>();
  late final AppLifecycleListener _lifecycle;
  AuthStatus _lastStatus = AuthStatus.booting;
  DateTime? _backgroundedAt;

  /// The home UI is only built after the first successful unlock, so a
  /// PIN-locked cold start never fires data requests behind the lock.
  bool _unlockedOnce = false;

  @override
  void initState() {
    super.initState();
    _auth.addListener(_onAuthChanged);
    _lifecycle = AppLifecycleListener(onStateChange: _onLifecycle);
  }

  @override
  void dispose() {
    _auth.removeListener(_onAuthChanged);
    _lifecycle.dispose();
    super.dispose();
  }

  void _onLifecycle(AppLifecycleState state) {
    if (state == AppLifecycleState.hidden || state == AppLifecycleState.paused) {
      _backgroundedAt ??= DateTime.now();
    } else if (state == AppLifecycleState.resumed) {
      final since = _backgroundedAt;
      _backgroundedAt = null;
      if (since != null && DateTime.now().difference(since) >= AppConfig.autoLockAfter) {
        _auth.lockNow();
      }
    }
  }

  void _onAuthChanged() {
    final s = _auth.status;
    if (s == AuthStatus.signedIn) _unlockedOnce = true;

    final wasIn = _lastStatus == AuthStatus.signedIn || _lastStatus == AuthStatus.pinLocked;
    final isIn = s == AuthStatus.signedIn || s == AuthStatus.pinLocked;
    if (wasIn != isIn) {
      // Entering or leaving the app: drop any stacked auth / detail pages.
      if (!isIn) {
        _unlockedOnce = false;
        context.read<LibraryController>().reset();
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _navigatorKey.currentState?.popUntil((r) => r.isFirst);
      });
    }
    _lastStatus = s;
  }

  @override
  Widget build(BuildContext context) {
    final status = context.watch<AuthController>().status;
    return MaterialApp(
      title: 'The Boys Theater',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark(),
      navigatorKey: _navigatorKey,
      home: AnimatedSwitcher(
        duration: const Duration(milliseconds: 600),
        switchInCurve: Curves.easeOutCubic,
        child: switch (status) {
          AuthStatus.booting || AuthStatus.offline => const SplashScreen(key: ValueKey('splash')),
          AuthStatus.signedOut => const WelcomeScreen(key: ValueKey('welcome')),
          AuthStatus.pinLocked when !_unlockedOnce => const ColoredBox(key: ValueKey('locked'), color: AppColors.bg),
          AuthStatus.signedIn || AuthStatus.pinLocked => const MainShell(key: ValueKey('shell')),
        },
      ),
      builder: (context, child) => Stack(children: [
        ?child,
        // The lock sits above every route, so the user's place is kept.
        Positioned.fill(
          child: IgnorePointer(
            ignoring: status != AuthStatus.pinLocked,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 350),
              child: status == AuthStatus.pinLocked ? const PinLockScreen() : const SizedBox.shrink(),
            ),
          ),
        ),
      ]),
    );
  }
}
