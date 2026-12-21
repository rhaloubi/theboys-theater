import 'package:dio/dio.dart';

import 'config.dart';
import 'token_store.dart';

class ApiException implements Exception {
  ApiException(this.message, {this.status, this.code = 'UNKNOWN'});

  final String message;
  final int? status;
  final String code;

  bool get isNetwork => code == 'NETWORK';

  @override
  String toString() => message;
}

/// Codes that mean "this session is no longer valid".
const _sessionEndingCodes = {
  'UNAUTHORIZED',
  'PIN_LOCKED_OUT',
  'ACCOUNT_PENDING',
  'ACCOUNT_REJECTED',
  'ACCOUNT_SUSPENDED',
  'ACCOUNT_UNAVAILABLE',
};

class ApiClient {
  ApiClient(this.tokens)
      : _dio = Dio(BaseOptions(
          baseUrl: AppConfig.mobileApi,
          connectTimeout: const Duration(seconds: 15),
          receiveTimeout: const Duration(seconds: 30),
          contentType: Headers.jsonContentType,
          responseType: ResponseType.json,
        )) {
    _dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
      final token = tokens.current;
      if (token != null) options.headers['Authorization'] = 'Bearer $token';
      handler.next(options);
    }));
  }

  final TokenStore tokens;
  final Dio _dio;

  /// Set by AuthController: called when the server ends the session.
  void Function(ApiException e)? onSessionEnded;

  /// Set by AuthController: called when the server asks for the PIN.
  void Function()? onPinRequired;

  Future<Map<String, dynamic>> get(String path, {Map<String, dynamic>? query}) =>
      _send('GET', path, query: query);

  Future<Map<String, dynamic>> post(String path, {Object? data, bool silent = false}) =>
      _send('POST', path, data: data ?? const {}, silent: silent);

  Future<Map<String, dynamic>> patch(String path, {Object? data}) =>
      _send('PATCH', path, data: data ?? const {});

  Future<Map<String, dynamic>> delete(String path,
          {Object? data, Map<String, dynamic>? query}) =>
      _send('DELETE', path, data: data, query: query);

  Future<Map<String, dynamic>> _send(
    String method,
    String path, {
    Object? data,
    Map<String, dynamic>? query,
    bool silent = false,
  }) async {
    try {
      final res = await _dio.request<dynamic>(
        path,
        data: data,
        queryParameters: query,
        options: Options(method: method),
      );
      final body = res.data;
      return body is Map<String, dynamic> ? body : <String, dynamic>{};
    } on DioException catch (e) {
      final err = _toApiException(e);
      if (!silent && tokens.current != null) {
        if (err.code == 'PIN_REQUIRED') {
          onPinRequired?.call();
        } else if (_sessionEndingCodes.contains(err.code)) {
          onSessionEnded?.call(err);
        }
      }
      throw err;
    }
  }

  ApiException _toApiException(DioException e) {
    final res = e.response;
    if (res == null) {
      return ApiException(
        "Can't reach the theater right now. Check your connection.",
        code: 'NETWORK',
      );
    }
    final body = res.data;
    if (body is Map && body['error'] is String) {
      return ApiException(
        body['error'] as String,
        status: res.statusCode,
        code: (body['code'] as String?) ?? 'HTTP_${res.statusCode}',
      );
    }
    return ApiException(
      'Something went wrong (${res.statusCode}).',
      status: res.statusCode,
      code: 'HTTP_${res.statusCode}',
    );
  }
}
