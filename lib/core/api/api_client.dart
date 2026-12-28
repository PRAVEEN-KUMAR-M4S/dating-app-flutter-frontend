import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart' show MediaType;

import '../errors/app_exception.dart';
import '../errors/error_messages.dart';

/// Error from the Express backend with its machine code.
class ApiException extends AppException {
  const ApiException(super.message, {required this.code});

  final String code;
}

/// Returns a fresh Firebase ID token for the signed-in user, or null.
typedef IdTokenProvider = Future<String?> Function();

/// Common HTTP client for the Kindred Express API.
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

  // The free Render backend can take about 15-30 seconds to wake up.
  static const Duration _timeout = Duration(seconds: 60);

  final String _baseUrl;
  final IdTokenProvider _idTokenProvider;
  final http.Client _client;

  /// GET [path] and return the decoded JSON as [T].
  Future<T> get<T>(String path) async {
    final Map<String, String> headers = await _headers();
    final http.Response response = await _send(
      () => _client.get(Uri.parse('$_baseUrl$path'), headers: headers),
    );
    return _result<T>(response);
  }

  /// POST a JSON [body] to [path] and return the decoded JSON as [T].
  Future<T> post<T>(String path, Map<String, dynamic> body) async {
    final Map<String, String> headers = await _headers();
    final http.Response response = await _send(
      () => _client.post(
        Uri.parse('$_baseUrl$path'),
        headers: headers,
        body: jsonEncode(body),
      ),
    );
    return _result<T>(response);
  }

  /// POST one JPEG file to [path] and return the decoded JSON as [T].
  Future<T> postImage<T>(
    String path, {
    required Uint8List bytes,
    String filename = 'photo.jpg',
  }) async {
    final Map<String, String> headers = await _headers(json: false);
    final http.MultipartRequest request = http.MultipartRequest(
      'POST',
      Uri.parse('$_baseUrl$path'),
    );
    request.headers.addAll(headers);
    request.files.add(
      http.MultipartFile.fromBytes(
        'file',
        bytes,
        filename: filename,
        contentType: MediaType('image', 'jpeg'),
      ),
    );
    final http.Response response = await _send(() async {
      final http.StreamedResponse streamed = await _client.send(request);
      return http.Response.fromStream(streamed);
    });
    return _result<T>(response);
  }

  T _result<T>(http.Response response) {
    if (response.statusCode < 200 || response.statusCode >= 300) {
      _throwFor(response);
    }
    final Object? decoded = _decode(response.body);
    if (decoded is! T) {
      throw const AppException(ErrorMessages.unexpected);
    }
    return decoded;
  }

  Future<Map<String, String>> _headers({bool json = true}) async {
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
      if (json) 'Content-Type': 'application/json',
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
      throw const ApiException(
        ErrorMessages.sessionExpired,
        code: 'unauthorized',
      );
    }
    if (response.statusCode >= 500 || code == 'internal') {
      throw const ApiException(ErrorMessages.unexpected, code: 'internal');
    }
    throw ApiException(
      message.isNotEmpty ? message : ErrorMessages.unexpected,
      code: code,
    );
  }
}
