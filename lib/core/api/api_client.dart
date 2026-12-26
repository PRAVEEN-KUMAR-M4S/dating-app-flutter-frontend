import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../errors/app_exception.dart';
import '../errors/error_messages.dart';

/// Error from the Express backend with its machine code and HTTP status.
class ApiException extends AppException {
  const ApiException(
    super.message, {
    required this.code,
    required this.statusCode,
  });

  final String code;
  final int statusCode;
}

/// Returns a fresh Firebase ID token for the signed-in user, or null.
typedef IdTokenProvider = Future<String?> Function();

/// Small HTTP client for the Kindred Express API.
/// Adds the Firebase ID token and turns errors into [AppException].
class ApiClient {
  ApiClient({
    required String baseUrl,
    required IdTokenProvider idTokenProvider,
    http.Client? httpClient,
  }) : _baseUrl = baseUrl.endsWith('/')
           ? baseUrl.substring(0, baseUrl.length - 1)
           : baseUrl,
       _idTokenProvider = idTokenProvider,
       _client = httpClient ?? http.Client();

  static const Duration _timeout = Duration(seconds: 15);

  final String _baseUrl;
  final IdTokenProvider _idTokenProvider;
  final http.Client _client;

  // ------------------------------------------------------------
  // POST JSON
  // ------------------------------------------------------------

  /// POST a JSON body and return the decoded JSON object.
  Future<Map<String, dynamic>> postJson(
    String path,
    Map<String, dynamic> body,
  ) async {
    const String method = 'POST';
    final String url = '$_baseUrl$path';

    final Map<String, String> headers = await _headers();

    _logRequest(method: method, url: url, body: body);

    final Stopwatch stopwatch = Stopwatch()..start();

    final http.Response response = await _send(
      () => _client.post(
        Uri.parse(url),
        headers: headers,
        body: jsonEncode(body),
      ),
    );

    stopwatch.stop();

    _logResponse(
      method: method,
      url: url,
      response: response,
      duration: stopwatch.elapsed,
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      _throwFor(response);
    }

    final Object? decoded = _decode(response.body);

    if (decoded is! Map) {
      throw const AppException(ErrorMessages.unexpected);
    }

    return Map<String, dynamic>.from(decoded);
  }

  // ------------------------------------------------------------
  // GET LIST
  // ------------------------------------------------------------

  /// GET a JSON array.
  Future<List<dynamic>> getList(String path) async {
    const String method = 'GET';
    final String url = '$_baseUrl$path';

    final Map<String, String> headers = await _headers();

    _logRequest(method: method, url: url);

    final Stopwatch stopwatch = Stopwatch()..start();

    final http.Response response = await _send(
      () => _client.get(Uri.parse(url), headers: headers),
    );

    stopwatch.stop();

    _logResponse(
      method: method,
      url: url,
      response: response,
      duration: stopwatch.elapsed,
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      _throwFor(response);
    }

    final Object? decoded = _decode(response.body);

    if (decoded is! List) {
      throw const AppException(ErrorMessages.unexpected);
    }

    return decoded;
  }

  // ------------------------------------------------------------
  // HEADERS
  // ------------------------------------------------------------

  Future<Map<String, String>> _headers() async {
    String? token;

    try {
      token = await _idTokenProvider();
    } catch (_) {
      token = null;
    }

    if (token == null || token.isEmpty) {
      throw const AppException(ErrorMessages.sessionExpired);
    }

    return <String, String>{
      'Authorization': 'Bearer $token',
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
  }

  // ------------------------------------------------------------
  // HTTP REQUEST HANDLING
  // ------------------------------------------------------------

  Future<http.Response> _send(Future<http.Response> Function() request) async {
    try {
      return await request().timeout(_timeout);
    } on TimeoutException {
      _logNetworkError('Request timed out after ${_timeout.inSeconds}s');
      throw const AppException(ErrorMessages.network);
    } on http.ClientException catch (e) {
      _logNetworkError('HTTP Client Exception: $e');
      throw const AppException(ErrorMessages.network);
    } catch (e, stackTrace) {
      _logNetworkError('Unexpected network error: $e');

      if (kDebugMode) {
        debugPrintStack(stackTrace: stackTrace);
      }

      throw const AppException(ErrorMessages.network);
    }
  }

  // ------------------------------------------------------------
  // RESPONSE DECODING
  // ------------------------------------------------------------

  Object? _decode(String body) {
    if (body.trim().isEmpty) return null;

    try {
      return jsonDecode(body);
    } catch (_) {
      return null;
    }
  }

  // ------------------------------------------------------------
  // ERROR HANDLING
  // ------------------------------------------------------------

  Never _throwFor(http.Response response) {
    String code = 'unknown';
    String message = '';

    final Object? decoded = _decode(response.body);

    if (decoded is Map && decoded['error'] is Map) {
      final Map<dynamic, dynamic> error = decoded['error'] as Map;

      code = error['code']?.toString() ?? code;
      message = error['message']?.toString() ?? '';
    }

    if (response.statusCode == 401 || code == 'unauthorized') {
      throw ApiException(
        ErrorMessages.sessionExpired,
        code: 'unauthorized',
        statusCode: response.statusCode,
      );
    }

    if (response.statusCode >= 500 || code == 'internal') {
      throw ApiException(
        ErrorMessages.unexpected,
        code: 'internal',
        statusCode: response.statusCode,
      );
    }

    throw ApiException(
      message.isNotEmpty ? message : ErrorMessages.unexpected,
      code: code,
      statusCode: response.statusCode,
    );
  }

  // ------------------------------------------------------------
  // API LOGGING
  // ------------------------------------------------------------

  void _logRequest({
    required String method,
    required String url,
    Map<String, dynamic>? body,
  }) {
    if (!kDebugMode) return;

    debugPrint('');
    debugPrint('┌──────────────── API REQUEST ────────────────');
    debugPrint('│ Method: $method');
    debugPrint('│ URL: $url');

    if (body != null) {
      debugPrint('│ Request Body:');
      _logJson(_sanitize(body));
    }

    debugPrint('└────────────────────────────────────────────');
  }

  void _logResponse({
    required String method,
    required String url,
    required http.Response response,
    required Duration duration,
  }) {
    if (!kDebugMode) return;

    final bool success =
        response.statusCode >= 200 && response.statusCode < 300;

    debugPrint('');
    debugPrint('┌──────────────── API RESPONSE ──────────────');
    debugPrint('│ Status: ${success ? 'SUCCESS' : 'FAILURE'}');
    debugPrint('│ Method: $method');
    debugPrint('│ URL: $url');
    debugPrint('│ Status Code: ${response.statusCode}');
    debugPrint('│ Duration: ${duration.inMilliseconds} ms');
    debugPrint('│ Response Body:');

    final Object? decoded = _decode(response.body);

    if (decoded is Map) {
      _logJson(_sanitize(Map<String, dynamic>.from(decoded)));
    } else if (decoded is List) {
      debugPrint('│ ${jsonEncode(decoded)}');
    } else {
      debugPrint('│ ${response.body}');
    }

    debugPrint('└────────────────────────────────────────────');
    debugPrint('');
  }

  /// Masks sensitive values before logging JSON.
  Map<String, dynamic> _sanitize(Map<String, dynamic> data) {
    const Set<String> sensitiveKeys = {
      'password',
      'confirmpassword',
      'token',
      'idtoken',
      'accesstoken',
      'refreshtoken',
      'authorization',
      'email',
      'phone',
      'phonenumber',
    };

    return data.map((key, value) {
      if (sensitiveKeys.contains(key.toLowerCase())) {
        return MapEntry(key, '***');
      }

      if (value is Map) {
        return MapEntry(key, _sanitize(Map<String, dynamic>.from(value)));
      }

      if (value is List) {
        return MapEntry(
          key,
          value.map((item) {
            if (item is Map) {
              return _sanitize(Map<String, dynamic>.from(item));
            }
            return item;
          }).toList(),
        );
      }

      return MapEntry(key, value);
    });
  }

  /// Pretty prints JSON in debug console.
  void _logJson(Object data) {
    if (!kDebugMode) return;

    const JsonEncoder encoder = JsonEncoder.withIndent('  ');
    final String formatted = encoder.convert(data);

    for (final String line in formatted.split('\n')) {
      debugPrint('│ $line');
    }
  }

  void _logNetworkError(String message) {
    if (!kDebugMode) return;

    debugPrint('');
    debugPrint('┌──────────────── API NETWORK ERROR ─────────');
    debugPrint('│ $message');
    debugPrint('└────────────────────────────────────────────');
    debugPrint('');
  }
}
