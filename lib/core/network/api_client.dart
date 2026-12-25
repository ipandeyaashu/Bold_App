import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../../helper/logger/app_logger.dart';

/// Error thrown by [ApiClient] with a message that is safe to show in the UI.
class ApiException implements Exception {
  final String message;
  final int? statusCode;

  /// Field-level errors parsed from FastAPI 422 `detail[]` (`loc` → `msg`).
  final Map<String, String> fieldErrors;

  /// True when the request ran out of time (the server may still finish it).
  final bool isTimeout;

  const ApiException(
      this.message, {
        this.statusCode,
        this.fieldErrors = const {},
        this.isTimeout = false,
      });

  bool get isUnauthorized => statusCode == 401;

  @override
  String toString() => message;
}

/// Minimal JSON-over-HTTP client (package:http).
class ApiClient {
  ApiClient({http.Client? client, this.timeout = const Duration(seconds: 20)})
      : _client = client ?? http.Client();

  final http.Client _client;
  final Duration timeout;

  Future<Map<String, dynamic>> getJson(
      String url, {
        Map<String, String>? headers,
        Duration? timeout,
      }) => _send('GET', url, headers: headers, timeout: timeout);

  /// GET for endpoints that answer with a JSON array (e.g. subscription plans).
  /// [getJson] would drop an array, so lists use this.
  Future<List<dynamic>> getJsonList(
      String url, {
        Map<String, String>? headers,
      }) async {
    final decoded = await _request('GET', url, headers: headers);
    return decoded is List ? decoded : <dynamic>[];
  }

  /// GET that returns the decoded JSON as it is (object or array).
  Future<dynamic> getAny(String url, {Map<String, String>? headers}) =>
      _request('GET', url, headers: headers);

  /// [timeout] overrides the default for slow calls (scanner / algo runs).
  Future<Map<String, dynamic>> postJson(
      String url,
      Map<String, dynamic> body, {
        Map<String, String>? headers,
        Duration? timeout,
      }) => _send('POST', url, body: body, headers: headers, timeout: timeout);

  Future<Map<String, dynamic>> patchJson(
      String url,
      Map<String, dynamic> body, {
        Map<String, String>? headers,
      }) => _send('PATCH', url, body: body, headers: headers);

  /// DELETE with an optional JSON body (e.g. DELETE /users/me needs the
  /// current password).
  Future<Map<String, dynamic>> deleteJson(
      String url, {
        Map<String, dynamic>? body,
        Map<String, String>? headers,
      }) => _send('DELETE', url, body: body, headers: headers);

  Future<Map<String, dynamic>> _send(
      String method,
      String url, {
        Map<String, dynamic>? body,
        Map<String, String>? headers,
        Duration? timeout,
      }) async {
    final decoded = await _request(
      method,
      url,
      body: body,
      headers: headers,
      timeout: timeout,
    );
    return decoded is Map<String, dynamic> ? decoded : <String, dynamic>{};
  }

  /// Does the request and returns the decoded JSON as it is (object or array).
  Future<dynamic> _request(
      String method,
      String url, {
        Map<String, dynamic>? body,
        Map<String, String>? headers,
        Duration? timeout,
      }) async {
    // NOTE: the body is never logged (it can hold passwords / personal data).
    AppLogger.i('API → $method $url');
    try {
      final res = await _perform(
        method,
        url,
        body,
        headers,
      ).timeout(timeout ?? this.timeout);
      final decoded = _decode(res.body);

      if (res.statusCode >= 200 && res.statusCode < 300) {
        AppLogger.success('API ← ${res.statusCode} $method $url');
        return decoded;
      }
      final message = _extractError(decoded, res.statusCode);
      final fieldErrors = res.statusCode == 422
          ? _extractFieldErrors(decoded)
          : const <String, String>{};
      AppLogger.e('API ← ${res.statusCode} $method $url — $message');
      throw ApiException(
        message,
        statusCode: res.statusCode,
        fieldErrors: fieldErrors,
      );
    } on ApiException {
      rethrow;
    } on TimeoutException catch (e, st) {
      AppLogger.e('API timeout $method $url', error: e, stackTrace: st);
      throw const ApiException(
        'Request timed out. Please try again.',
        isTimeout: true,
      );
    } on SocketException catch (e, st) {
      AppLogger.e('API no connection $method $url', error: e, stackTrace: st);
      throw const ApiException('No internet connection.');
    } on http.ClientException catch (e, st) {
      AppLogger.e('API unreachable $method $url', error: e, stackTrace: st);
      throw const ApiException('Could not reach the server.');
    } on FormatException catch (e, st) {
      AppLogger.e('API bad response $method $url', error: e, stackTrace: st);
      throw const ApiException('Unexpected response from the server.');
    }
  }

  Future<http.Response> _perform(
      String method,
      String url,
      Map<String, dynamic>? body,
      Map<String, String>? headers,
      ) async {
    final request = http.Request(method, Uri.parse(url))
      ..headers.addAll({
        'Accept': 'application/json',
        if (body != null) 'Content-Type': 'application/json',
        ...?headers,
      });
    if (body != null) request.body = jsonEncode(body);
    final streamed = await _client.send(request);
    return http.Response.fromStream(streamed);
  }

  dynamic _decode(String body) {
    if (body.trim().isEmpty) return null;
    try {
      return jsonDecode(body);
    } catch (_) {
      return null;
    }
  }

  /// Maps FastAPI 422 `detail[]` items (`loc`, `msg`) to leaf field names.
  Map<String, String> _extractFieldErrors(dynamic data) {
    final result = <String, String>{};
    if (data is Map && data['detail'] is List) {
      for (final item in data['detail'] as List) {
        if (item is Map && item['msg'] is String && item['loc'] is List) {
          final loc = item['loc'] as List;
          if (loc.isNotEmpty) {
            final field = '${loc.last}';
            result.putIfAbsent(field, () => item['msg'] as String);
          }
        }
      }
    }
    return result;
  }

  /// Handles FastAPI-style errors: {"detail": "msg"} or
  /// {"detail": [{"msg": "..."}]}, plus {"message": "..."}.
  String _extractError(dynamic data, int status) {
    if (data is Map) {
      final detail = data['detail'] ?? data['message'] ?? data['error'];
      if (detail is String && detail.isNotEmpty) return detail;
      if (detail is List && detail.isNotEmpty) {
        final first = detail.first;
        if (first is Map && first['msg'] is String) {
          return first['msg'] as String;
        }
        if (first is String) return first;
      }
    }
    if (status == 401) return 'Invalid email or password.';
    if (status == 409) return 'An account with this email already exists.';
    if (status == 422) return 'Please check the details you entered.';
    if (status >= 500) return 'Server error. Please try again later.';
    return 'Something went wrong ($status).';
  }

  void dispose() => _client.close();
}