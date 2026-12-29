import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb, kDebugMode, debugPrint;
import 'package:http/http.dart' as http;

class ApiException implements Exception {
  ApiException(this.message, {this.statusCode, this.payload});

  final String message;
  final int? statusCode;
  final Map<String, dynamic>? payload;

  @override
  String toString() => message;
}

class ApiClient {
  ApiClient({String? baseUrl, http.Client? httpClient})
    : _httpClient = httpClient ?? http.Client(),
      baseUrl = baseUrl ?? _getDefaultBaseUrl();

  static String _getDefaultBaseUrl() {
    // 1. Explicit override at build time (highest priority)
    // E.g.: flutter run --dart-define=API_BASE_URL=http://YOUR_PC_LAN_IP:5001/api
    const envUrl = String.fromEnvironment('API_BASE_URL');
    if (envUrl.isNotEmpty) {
      if (kDebugMode) {
        debugPrint('[ApiClient] Using compile-time API_BASE_URL: $envUrl');
      }
      return envUrl;
    }

    // 2. Local dev server — used whenever we're NOT in a release/production build.
    if (!const bool.fromEnvironment('dart.vm.product')) {
      if (kIsWeb) {
        return 'http://localhost:5001/api';
      }
      if (Platform.isAndroid) {
        // Standard Android emulator loopback host is 10.0.2.2.
        // For physical devices on local Wi-Fi, pass --dart-define=API_BASE_URL=http://<PC_LAN_IP>:5001/api
        // Current local Wi-Fi IP fallback is 192.168.0.24.
        const defaultDevUrl = 'http://10.0.2.2:5001/api';
        if (kDebugMode) {
          debugPrint('[ApiClient] Android debug connecting to: $defaultDevUrl '
              '(Note: on a physical device, run with --dart-define=API_BASE_URL=http://192.168.0.24:5001/api)');
        }
        return defaultDevUrl;
      }
      if (Platform.isIOS) {
        // iOS simulator connects to host PC via localhost/127.0.0.1
        const defaultDevUrl = 'http://127.0.0.1:5001/api';
        if (kDebugMode) {
          debugPrint('[ApiClient] iOS debug connecting to: $defaultDevUrl '
              '(Note: on a physical iPhone, run with --dart-define=API_BASE_URL=http://192.168.0.24:5001/api)');
        }
        return defaultDevUrl;
      }
      // Desktop fallback (Windows/macOS/Linux)
      return 'http://127.0.0.1:5001/api';
    }

    // 3. Production (release build only)
    return 'https://club-connect-app-cllb.onrender.com/api';
  }

  final String baseUrl;
  final http.Client _httpClient;
  String? _token;

  void setToken(String? token) {
    _token = token;
  }

  Future<dynamic> get(String path) => _request('GET', path);

  Future<dynamic> post(String path, {Object? body}) =>
      _request('POST', path, body: body);

  Future<dynamic> put(String path, {Object? body}) =>
      _request('PUT', path, body: body);

  Future<dynamic> patch(String path, {Object? body}) =>
      _request('PATCH', path, body: body);

  Future<dynamic> delete(String path, {Object? body}) =>
      _request('DELETE', path, body: body);

  Future<dynamic> uploadFile(String path, String filePath) async {
    final uri = Uri.parse('$baseUrl$path');
    final request = http.MultipartRequest('POST', uri);
    if (_token != null && _token!.isNotEmpty) {
      request.headers['Authorization'] = 'Bearer $_token';
    }
    request.files.add(await http.MultipartFile.fromPath('file', filePath));

    try {
      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      dynamic payload;
      if (response.body.isNotEmpty) {
        try {
          payload = jsonDecode(response.body);
        } catch (_) {}
      }

      if (response.statusCode < 200 || response.statusCode >= 300) {
        final payloadMap = payload is Map<String, dynamic> ? payload : null;
        final message = payloadMap?['message']?.toString() ??
            'Upload failed (${response.statusCode})';
        throw ApiException(
          message,
          statusCode: response.statusCode,
          payload: payloadMap,
        );
      }
      return payload;
    } catch (_) {
      throw ApiException(
        'Could not connect to the backend during upload. Check that the server is running.',
      );
    }
  }

  Future<dynamic> _request(String method, String path, {Object? body}) async {
    final uri = Uri.parse('$baseUrl$path');
    final headers = <String, String>{
      'Content-Type': 'application/json',
      if (_token != null && _token!.isNotEmpty)
        'Authorization': 'Bearer $_token',
    };

    late http.Response response;
    final encoded = body == null ? null : jsonEncode(body);

    try {
      switch (method) {
        case 'GET':
          response = await _httpClient.get(uri, headers: headers);
        case 'POST':
          response = await _httpClient.post(
            uri,
            headers: headers,
            body: encoded,
          );
        case 'PUT':
          response = await _httpClient.put(
            uri,
            headers: headers,
            body: encoded,
          );
        case 'PATCH':
          response = await _httpClient.patch(
            uri,
            headers: headers,
            body: encoded,
          );
        case 'DELETE':
          response = await _httpClient.delete(
            uri,
            headers: headers,
            body: encoded,
          );
        default:
          throw ApiException('Unsupported method: $method');
      }
    } catch (_) {
      throw ApiException(
        'Could not connect to the backend. Check that the server is running and API_BASE_URL is correct.',
      );
    }

    dynamic payload;
    if (response.body.isNotEmpty) {
      try {
        payload = jsonDecode(response.body);
      } catch (_) {
        // Not a JSON payload, or malformed JSON
      }
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      final payloadMap = payload is Map<String, dynamic> ? payload : null;
      final message = payloadMap?['message']?.toString() ??
          'Request failed (${response.statusCode})';
      throw ApiException(
        message,
        statusCode: response.statusCode,
        payload: payloadMap,
      );
    }

    return payload;
  }

  Future<void> downloadFile(String path, String savePath) async {
    final uri = Uri.parse('$baseUrl$path');
    final headers = <String, String>{};
    if (_token != null && _token!.isNotEmpty) {
      headers['Authorization'] = 'Bearer $_token';
    }

    final response = await _httpClient.get(uri, headers: headers);
    
    if (response.statusCode >= 200 && response.statusCode < 300) {
      final file = File(savePath);
      await file.writeAsBytes(response.bodyBytes);
    } else {
      throw ApiException(
        'Failed to download file: ${response.statusCode}',
        statusCode: response.statusCode,
      );
    }
  }
}
