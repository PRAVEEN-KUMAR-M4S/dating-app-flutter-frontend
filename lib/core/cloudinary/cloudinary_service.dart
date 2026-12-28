import 'dart:typed_data';

import 'package:flutter_image_compress/flutter_image_compress.dart';

import '../api/api_client.dart';
import '../api/api_routes.dart';
import '../errors/app_exception.dart';
import '../errors/error_messages.dart';

/// Result of one Cloudinary upload.
class CloudinaryImage {
  const CloudinaryImage({required this.secureUrl, required this.publicId});

  final String secureUrl;
  final String publicId;
}

/// Photo upload and delivery helpers.
///
/// The image is compressed on the phone, uploaded to the Node.js API, and the
/// API sends it to Cloudinary. The API secret stays on the server.
class CloudinaryService {
  CloudinaryService({required ApiClient apiClient}) : _api = apiClient;

  /// Compression limits for uploads.
  static const int maxWidth = 1280;
  static const int maxHeight = 1280;
  static const int quality = 80;

  /// Fixed delivery widths. Keep this set small to save credits.
  static const int thumbnailWidth = 400;
  static const int detailWidth = 800;

  final ApiClient _api;

  /// Compress the photo, then send it to POST /api/cloudinary/upload.
  Future<CloudinaryImage> uploadImage(String filePath) async {
    final Uint8List bytes = await _compress(filePath);
    final Map<String, dynamic> json = await _api
        .postImage<Map<String, dynamic>>(
          ApiRoutes.cloudinaryUpload,
          bytes: bytes,
        );

    final Object? secureUrl = json['secureUrl'];
    final Object? publicId = json['publicId'];
    if (secureUrl is! String ||
        secureUrl.isEmpty ||
        publicId is! String ||
        publicId.isEmpty) {
      throw const AppException(ErrorMessages.photoUpload);
    }

    return CloudinaryImage(secureUrl: secureUrl, publicId: publicId);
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
}
