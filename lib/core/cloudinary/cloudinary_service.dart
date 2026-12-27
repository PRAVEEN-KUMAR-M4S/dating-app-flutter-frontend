import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart' show MediaType;

import '../api/api_client.dart' show IdTokenProvider;
import '../errors/app_exception.dart';
import '../errors/error_messages.dart';

/// Result of one Cloudinary upload.
class CloudinaryImage {
  const CloudinaryImage({required this.secureUrl, required this.publicId});

  final String secureUrl;
  final String publicId;
}

/// Cloudinary upload and delivery helpers.
///
/// The image is compressed on the phone, uploaded to the Node.js API, and the
/// API sends it to Cloudinary. The API secret stays on the server.
class CloudinaryService {
  CloudinaryService({
    required String apiBaseUrl,
    required IdTokenProvider idTokenProvider,
    http.Client? httpClient,
  }) : _baseUrl = apiBaseUrl.endsWith('/')
           ? apiBaseUrl.substring(0, apiBaseUrl.length - 1)
           : apiBaseUrl,
       _idTokenProvider = idTokenProvider,
       _client = httpClient ?? http.Client();

  /// Compression limits for uploads.
  static const int maxWidth = 1280;
  static const int maxHeight = 1280;
  static const int quality = 80;

  /// Fixed delivery widths. Keep this set small to save credits.
  static const int thumbnailWidth = 400;
  static const int detailWidth = 800;

  static const Duration _timeout = Duration(seconds: 30);

  final String _baseUrl;
  final IdTokenProvider _idTokenProvider;
  final http.Client _client;

  // ------------------------------------------------------------
  // UPLOAD
  // ------------------------------------------------------------

  /// Compress the photo, then send it to POST /api/cloudinary/upload.
  Future<CloudinaryImage> uploadImage(String filePath) async {
    final Uint8List compressed = await _compress(filePath);
    final Map<String, String> headers = await _authHeaders();

    final http.MultipartRequest request = http.MultipartRequest(
      'POST',
      Uri.parse('$_baseUrl/api/cloudinary/upload'),
    );
    request.headers.addAll(headers);
    request.files.add(
      http.MultipartFile.fromBytes(
        'file',
        compressed,
        filename: 'photo.jpg',
        contentType: MediaType('image', 'jpeg'),
      ),
    );

    try {
      final http.StreamedResponse streamed = await _client
          .send(request)
          .timeout(_timeout);
      final http.Response response = await http.Response.fromStream(streamed);

      if (response.statusCode != 200) {
        throw AppException(_errorMessage(response));
      }

      final Object? decoded = jsonDecode(response.body);
      if (decoded is! Map) {
        throw const AppException(ErrorMessages.photoUpload);
      }

      final Object? secureUrl = decoded['secureUrl'];
      final Object? publicId = decoded['publicId'];
      if (secureUrl is! String ||
          secureUrl.isEmpty ||
          publicId is! String ||
          publicId.isEmpty) {
        throw const AppException(ErrorMessages.photoUpload);
      }

      return CloudinaryImage(secureUrl: secureUrl, publicId: publicId);
    } on AppException {
      rethrow;
    } on TimeoutException {
      throw const AppException(ErrorMessages.network);
    } on http.ClientException {
      throw const AppException(ErrorMessages.network);
    } catch (_) {
      throw const AppException(ErrorMessages.photoUpload);
    }
  }

  Future<Uint8List> _compress(String filePath) async {
    try {
      final Uint8List? bytes = await FlutterImageCompress.compressWithFile(
        filePath,
        minWidth: maxWidth,
        minHeight: maxHeight,
        quality: quality,
        format: CompressFormat.jpeg,
      );
      if (bytes == null || bytes.isEmpty) {
        throw const AppException(ErrorMessages.photoUpload);
      }
      return bytes;
    } on AppException {
      rethrow;
    } catch (_) {
      throw const AppException(ErrorMessages.photoUpload);
    }
  }

  String _errorMessage(http.Response response) {
    if (response.statusCode == 401) return ErrorMessages.sessionExpired;
    try {
      final Object? decoded = jsonDecode(response.body);
      if (decoded is Map && decoded['error'] is Map) {
        final Object? message = (decoded['error'] as Map)['message'];
        if (message is String && message.trim().isNotEmpty) {
          return message.trim();
        }
      }
    } catch (_) {}
    return ErrorMessages.photoUpload;
  }

  // ------------------------------------------------------------
  // DELIVERY
  // ------------------------------------------------------------

  /// Add f_auto, q_auto and a fixed width to a Cloudinary URL.
  ///
  /// Use [thumbnailWidth] for small tiles and [detailWidth] for full views.
  String getOptimizedUrl(String secureUrl, {int width = detailWidth}) {
    final String url = secureUrl.trim();
    if (url.isEmpty) return '';

    final Uri? uri = Uri.tryParse(url);
    if (uri == null || !uri.host.endsWith('cloudinary.com')) return url;

    const String marker = '/upload/';
    final int index = url.indexOf(marker);
    if (index < 0) return url;

    final String prefix = url.substring(0, index + marker.length);
    final String rest = url.substring(index + marker.length);
    if (rest.startsWith('f_auto,q_auto,w_')) return url;

    return '$prefix/f_auto,q_auto,w_$width/$rest';
  }

  // ------------------------------------------------------------
  // HEADERS
  // ------------------------------------------------------------

  Future<Map<String, String>> _authHeaders() async {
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
      'Accept': 'application/json',
    };
  }
}
