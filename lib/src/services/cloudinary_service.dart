import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

class CloudinaryService {
  static const String _cloudName = 'n0fmrr9k';
  static const String _uploadPreset = 'wce_club_connect';
  static const String _apiUrl =
      'https://api.cloudinary.com/v1_1/$_cloudName/image/upload';

  /// Uploads an image file to Cloudinary and returns the secure URL.
  static Future<String?> uploadImage(File imageFile) async {
    try {
      final request = http.MultipartRequest('POST', Uri.parse(_apiUrl));
      request.fields['upload_preset'] = _uploadPreset;
      request.files.add(
        await http.MultipartFile.fromPath(
          'file',
          imageFile.path,
        ),
      );

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        final Map<String, dynamic> responseData = json.decode(response.body);
        return responseData['secure_url'] as String?;
      } else {
//         print('Failed to upload image: ${response.statusCode}');
//         print('Response body: ${response.body}');
        return null;
      }
    } catch (e) {
//       print('Exception during image upload: $e');
      return null;
    }
  }
  /// Uploads any file (e.g., PDF) to Cloudinary and returns the secure URL.
  static Future<String?> uploadFile(File file) async {
    try {
      final request = http.MultipartRequest(
          'POST', Uri.parse('https://api.cloudinary.com/v1_1/$_cloudName/auto/upload'));
      request.fields['upload_preset'] = _uploadPreset;
      request.files.add(
        await http.MultipartFile.fromPath(
          'file',
          file.path,
        ),
      );

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        final Map<String, dynamic> responseData = json.decode(response.body);
        return responseData['secure_url'] as String?;
      } else {
        return null;
      }
    } catch (e) {
      return null;
    }
  }
  /// Generates a direct-download attachment URL for a Cloudinary asset.
  /// Inserts `fl_attachment:<filename>` so browsers/Android immediately download
  /// the file with a clean name rather than displaying a web link.
  static String getDownloadUrl(String url, {String? filename}) {
    if (url.isEmpty) return url;
    if (!url.contains('cloudinary.com')) return url;
    if (url.contains('fl_attachment')) return url;

    String flag = 'fl_attachment';
    if (filename != null && filename.trim().isNotEmpty) {
      final clean = filename
          .trim()
          .replaceAll(RegExp(r'[^a-zA-Z0-9_\-]'), '_')
          .replaceAll(RegExp(r'_+'), '_');
      if (clean.isNotEmpty) {
        flag = 'fl_attachment:$clean';
      }
    }

    if (url.contains('/upload/')) {
      return url.replaceFirst('/upload/', '/upload/$flag/');
    }

    return url;
  }

  /// Transforms a Cloudinary image URL to serve an optimized (WebP/AVIF, compressed) asset.
  /// Automatically compresses quality (q_auto) and auto-selects modern format (f_auto).
  /// If [maxWidth] is specified, downscales images larger than that width to save bandwidth.
  static String optimizeUrl(String? url, {int? maxWidth}) {
    if (url == null || url.isEmpty) return '';
    if (!url.contains('cloudinary.com') || !url.contains('/upload/')) return url;
    if (url.contains('/f_auto') || url.contains('/q_auto')) return url; // Already transformed

    final flag = maxWidth != null
        ? 'f_auto,q_auto,w_$maxWidth,c_limit'
        : 'f_auto,q_auto';

    return url.replaceFirst('/upload/', '/upload/$flag/');
  }
}
