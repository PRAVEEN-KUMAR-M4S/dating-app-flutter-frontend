import 'dart:async';
import 'dart:convert';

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

  /// POST a JSON body and return the decoded JSON object.
  Future<Map<String, dynamic>> postJson(
    String path,
    Map<String, dynamic> body,
  ) async {
    final Map<String, String> headers = await _headers();
    final http.Response response = await _send(
      () => _client.post(
        Uri.parse('$_baseUrl$path'),
        headers: headers,
        body: jsonEncode(body),
      ),
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      _throwFor(response);
    }
    final Object? decoded = _decode(response.body);
    if (decoded is! Map) throw const AppException(ErrorMessages.unexpected);
    return Map<String, dynamic>.from(decoded);
  }

  /// GET a JSON array.
  Future<List<dynamic>> getList(String path) async {
    final Map<String, String> headers = await _headers();
    final http.Response response = await _send(
      () => _client.get(Uri.parse('$_baseUrl$path'), headers: headers),
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      _throwFor(response);
    }
    final Object? decoded = _decode(response.body);
    if (decoded is! List) throw const AppException(ErrorMessages.unexpected);
    return decoded;
  }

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

  Future<http.Response> _send(Future<http.Response> Function() request) async {
    try {
      return await request().timeout(_timeout);
    } on TimeoutException {
      throw const AppException(ErrorMessages.network);
    } on http.ClientException {
      throw const AppException(ErrorMessages.network);
    } catch (_) {
      throw const AppException(ErrorMessages.network);
    }
  }

  Object? _decode(String body) {
    if (body.trim().isEmpty) return null;
    try {
      return jsonDecode(body);
    } catch (_) {
      return null;
    }
  }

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
}
