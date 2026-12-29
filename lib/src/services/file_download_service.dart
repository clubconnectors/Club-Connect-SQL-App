import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:open_filex/open_filex.dart';
import 'package:share_plus/share_plus.dart';

class FileDownloadService {
  /// Resolves the proper file extension from URL, fallback, or content heuristics.
  static String _resolveExtension(String url, String? fallbackExt) {
    final uri = Uri.tryParse(url.trim());
    final path = uri?.path.toLowerCase() ?? '';

    if (path.endsWith('.pdf')) return '.pdf';
    if (path.endsWith('.docx')) return '.docx';
    if (path.endsWith('.doc')) return '.doc';
    if (path.endsWith('.xlsx')) return '.xlsx';
    if (path.endsWith('.xls')) return '.xls';
    if (path.endsWith('.csv')) return '.csv';
    if (path.endsWith('.png')) return '.png';
    if (path.endsWith('.jpg') || path.endsWith('.jpeg')) return '.jpg';
    if (path.endsWith('.webp')) return '.webp';

    if (fallbackExt != null && fallbackExt.trim().isNotEmpty) {
      final ext = fallbackExt.trim();
      return ext.startsWith('.') ? ext : '.$ext';
    }

    final lowerUrl = url.toLowerCase();
    if (lowerUrl.contains('/image/') || lowerUrl.contains('format=jpg')) {
      return '.jpg';
    }
    if (lowerUrl.contains('format=png')) {
      return '.png';
    }

    return '.pdf';
  }

  /// Sanitizes a filename to safe characters, stripping trailing/leading underscores.
  static String _sanitizeFilename(String filename, String extension) {
    final safeName = filename
        .trim()
        .replaceAll(RegExp(r'[^a-zA-Z0-9_\-]'), '_')
        .replaceAll(RegExp(r'_+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    return '${safeName.isEmpty ? "document" : safeName}$extension';
  }

  /// Downloads a file silently in the background from [url] and saves it locally
  /// with [filename] without automatically opening a system viewer.
  /// Useful for batch downloads (e.g. downloading all club reports).
  /// Returns the saved [File] if successful, or null on failure.
  static Future<File?> downloadFileSilently({
    required String url,
    required String filename,
    String? fileExtension,
  }) async {
    final trimmedUrl = url.trim();
    if (trimmedUrl.isEmpty || trimmedUrl == 'null') return null;

    final parsedUri = Uri.tryParse(trimmedUrl);
    if (parsedUri == null || !parsedUri.hasScheme) return null;

    final ext = _resolveExtension(trimmedUrl, fileExtension);
    final finalFileName = _sanitizeFilename(filename, ext);

    try {
      final dir = await getApplicationDocumentsDirectory();
      final file = File('${dir.path}/$finalFileName');

      try {
        final response = await http.get(parsedUri);
        if (response.statusCode == 200) {
          await file.writeAsBytes(response.bodyBytes);
          return file;
        } else if (await file.exists()) {
          return file;
        }
      } catch (_) {
        if (await file.exists()) {
          return file;
        }
      }
    } catch (_) {}
    return null;
  }

  /// Downloads a file silently in the background from [url],
  /// saves it locally to the device with [filename], and opens it directly
  /// using the system's native viewer (e.g. Google Drive PDF Viewer, Adobe, Gallery).
  ///
  /// The user never sees the raw URL; they just get the file directly.
  static Future<bool> downloadAndOpenFile({
    required BuildContext context,
    required String url,
    required String filename,
    String? fileExtension,
  }) async {
    final trimmedUrl = url.trim();
    if (trimmedUrl.isEmpty || trimmedUrl == 'null') {
      if (context.mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No document available to download.')),
        );
      }
      return false;
    }

    final parsedUri = Uri.tryParse(trimmedUrl);
    if (parsedUri == null || !parsedUri.hasScheme) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Invalid document link.')),
        );
      }
      return false;
    }

    final ext = _resolveExtension(trimmedUrl, fileExtension);
    final finalFileName = _sanitizeFilename(filename, ext);

    if (context.mounted) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Downloading $finalFileName...',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          duration: const Duration(seconds: 3),
        ),
      );
    }

    try {
      final dir = await getApplicationDocumentsDirectory();
      final file = File('${dir.path}/$finalFileName');

      try {
        final response = await http.get(parsedUri);
        if (response.statusCode == 200) {
          await file.writeAsBytes(response.bodyBytes);
        } else if (!await file.exists()) {
          throw Exception('Download failed with status: ${response.statusCode}');
        }
      } catch (netErr) {
        // If network request failed but file exists locally from previous download, open it
        if (!await file.exists()) {
          rethrow;
        }
      }

      // Directly open using the native system viewer
      final result = await OpenFilex.open(file.path);

      if (context.mounted) {
        if (result.type != ResultType.done) {
          ScaffoldMessenger.of(context).hideCurrentSnackBar();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('$finalFileName downloaded successfully.')),
          );
        }
      }
      return true;
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Download failed: $e')),
        );
      }
      return false;
    }
  }

  /// Downloads a file silently in the background and opens the native system share sheet
  /// (e.g. WhatsApp, LinkedIn, email, save to files).
  static Future<bool> downloadAndShareFile({
    required BuildContext context,
    required String url,
    required String filename,
    String? fileExtension,
    String? shareText,
  }) async {
    final trimmedUrl = url.trim();
    if (trimmedUrl.isEmpty || trimmedUrl == 'null') {
      if (context.mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No document available to share.')),
        );
      }
      return false;
    }

    final parsedUri = Uri.tryParse(trimmedUrl);
    if (parsedUri == null || !parsedUri.hasScheme) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Invalid document link.')),
        );
      }
      return false;
    }

    final ext = _resolveExtension(trimmedUrl, fileExtension);
    final finalFileName = _sanitizeFilename(filename, ext);

    if (context.mounted) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Preparing $finalFileName to share...',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          duration: const Duration(seconds: 3),
        ),
      );
    }

    try {
      final dir = await getApplicationDocumentsDirectory();
      final file = File('${dir.path}/$finalFileName');

      try {
        final response = await http.get(parsedUri);
        if (response.statusCode == 200) {
          await file.writeAsBytes(response.bodyBytes);
        } else if (!await file.exists()) {
          throw Exception('Download failed with status: ${response.statusCode}');
        }
      } catch (netErr) {
        if (!await file.exists()) {
          rethrow;
        }
      }

      // Compute sharePositionOrigin for iPad/tablet popover compatibility
      Rect? sharePositionOrigin;
      if (context.mounted) {
        try {
          final box = context.findRenderObject() as RenderBox?;
          if (box != null && box.hasSize) {
            sharePositionOrigin = box.localToGlobal(Offset.zero) & box.size;
          }
        } catch (_) {}
      }

      await Share.shareXFiles(
        [XFile(file.path)],
        text: shareText ?? finalFileName,
        sharePositionOrigin: sharePositionOrigin,
      );
      return true;
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Sharing failed: $e')),
        );
      }
      return false;
    }
  }
}
