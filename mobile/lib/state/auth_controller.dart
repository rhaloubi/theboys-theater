import 'dart:io' show Platform;

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';

import '../core/api_client.dart';
import '../core/token_store.dart';
import '../models/models.dart';

enum AuthStatus { booting, offline, signedOut, pinLocked, signedIn }

enum LoginOutcome { success, pending, rejected, suspended }

class AuthController extends ChangeNotifier {
  AuthController(this.api, this.tokens) {
    api.onSessionEnded = _onSessionEnded;
    api.onPinRequired = _onPinRequired;
  }

  final ApiClient api;
  final TokenStore tokens;

  AuthStatus status = AuthStatus.booting;
  Account? account;

  /// One-shot message for the sign-in screen (e.g. "account suspended").
  String? notice;

  bool get isSignedIn => status == AuthStatus.signedIn;

  void _set(AuthStatus s) {
    status = s;
    notifyListeners();
  }

  Future<void> bootstrap() async {
    final token = await tokens.read();
    if (token == null) return _set(AuthStatus.signedOut);
    try {
      final j = await api.get('/auth/me');
      account = Account.fromJson(j['account'] as Map<String, dynamic>);
      if (account!.hasPin) {
        // Cold start always asks for the PIN, enforced by the server too.
        await api.post('/auth/pin/lock', silent: true);
        _set(AuthStatus.pinLocked);
      } else {
        _set(AuthStatus.signedIn);
      }
    } on ApiException catch (e) {
      if (e.isNetwork) return _set(AuthStatus.offline);
      if (e.code == 'PIN_REQUIRED') return _set(AuthStatus.pinLocked);
      await tokens.clear();
      _set(AuthStatus.signedOut);
    }
  }

  Future<Map<String, String>> _deviceMeta() async {
    try {
      final info = DeviceInfoPlugin();
      if (Platform.isAndroid) {
        final a = await info.androidInfo;
        return {'deviceName': '${a.manufacturer} ${a.model}', 'platform': 'android'};
      }
      if (Platform.isIOS) {
        final i = await info.iosInfo;
        return {'deviceName': i.utsname.machine, 'platform': 'ios'};
      }
    } catch (_) {}
    return {'platform': defaultTargetPlatform.name};
  }

  /// Throws [ApiException] for wrong credentials / network problems.
  Future<LoginOutcome> login(String email, String password) async {
    try {
      final j = await api.post('/auth/login', silent: true, data: {
        'email': email.trim(),
        'password': password,
        ...await _deviceMeta(),
      });
      await tokens.write(j['token'] as String);
      account = Account.fromJson(j['account'] as Map<String, dynamic>);
      notice = null;
      // Login proves the password; a new device with a PIN still needs it.
      _set(account!.hasPin && !account!.pinVerified ? AuthStatus.pinLocked : AuthStatus.signedIn);
      return LoginOutcome.success;
    } on ApiException catch (e) {
      switch (e.code) {
        case 'ACCOUNT_PENDING':
          return LoginOutcome.pending;
        case 'ACCOUNT_REJECTED':
          return LoginOutcome.rejected;
        case 'ACCOUNT_SUSPENDED':
          return LoginOutcome.suspended;
      }
      rethrow;
    }
  }

  Future<void> register({
    required String displayName,
    required String email,
    required String password,
    String? note,
  }) async {
    await api.post('/auth/register', silent: true, data: {
      'displayName': displayName.trim(),
      'email': email.trim(),
      'password': password,
      if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
    });
  }

  Future<void> verifyPin(String pin) async {
    final j = await api.post('/auth/pin/verify', silent: true, data: {'pin': pin});
    account = Account.fromJson(j['account'] as Map<String, dynamic>);
    _set(AuthStatus.signedIn);
  }

  Future<void> setPin(String pin, String password) async {
    final j = await api.post('/auth/pin', data: {'pin': pin, 'password': password});
    account = Account.fromJson(j['account'] as Map<String, dynamic>);
    notifyListeners();
  }

  Future<void> removePin(String password) async {
    final j = await api.delete('/auth/pin', data: {'password': password});
    account = Account.fromJson(j['account'] as Map<String, dynamic>);
    notifyListeners();
  }

  Future<void> changePassword(String current, String next) =>
      api.post('/auth/password', data: {'currentPassword': current, 'newPassword': next});

  Future<void> updateProfile({String? displayName, String? avatarColor}) async {
    final j = await api.patch('/auth/me', data: {
      'displayName': ?displayName,
      'avatarColor': ?avatarColor,
    });
    account = Account.fromJson(j['account'] as Map<String, dynamic>);
    notifyListeners();
  }

  /// Called when the app returns from the background after the timeout.
  Future<void> lockNow() async {
    if (status != AuthStatus.signedIn || account?.hasPin != true) return;
    _set(AuthStatus.pinLocked);
    try {
      await api.post('/auth/pin/lock', silent: true);
    } catch (_) {}
  }

  Future<void> logout() async {
    try {
      await api.post('/auth/logout', silent: true);
    } catch (_) {}
    await _clear();
  }

  Future<void> _clear({String? message}) async {
    await tokens.clear();
    account = null;
    notice = message;
    _set(AuthStatus.signedOut);
  }

  void _onSessionEnded(ApiException e) {
    if (status == AuthStatus.signedOut) return;
    _clear(message: e.message);
  }

  void _onPinRequired() {
    if (status == AuthStatus.signedIn) _set(AuthStatus.pinLocked);
  }

  void retryBoot() {
    _set(AuthStatus.booting);
    bootstrap();
  }

  String? consumeNotice() {
    final n = notice;
    notice = null;
    return n;
  }
}
