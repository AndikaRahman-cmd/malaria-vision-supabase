import 'dart:convert';
import 'dart:io' show Platform;
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// Klien REST untuk backend Flask (pipeline PCD + klasifikasi).
class ApiService {
  ApiService._();

  static const String _prefKey = 'backend_base_url';

  static String get defaultBaseUrl {
    if (kIsWeb) return 'http://localhost:5000';
    if (Platform.isAndroid) return 'http://10.0.2.2:5000'; // emulator Android
    return 'http://localhost:5000';
  }

  static Future<String> getBaseUrl() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_prefKey) ?? defaultBaseUrl;
  }

  static Future<void> setBaseUrl(String url) async {
    final prefs = await SharedPreferences.getInstance();
    var clean = url.trim();
    while (clean.endsWith('/')) {
      clean = clean.substring(0, clean.length - 1);
    }
    await prefs.setString(_prefKey, clean);
  }

  static Future<bool> isOnline() async {
    try {
      final base = await getBaseUrl();
      final res = await http
          .get(Uri.parse('$base/api/health'))
          .timeout(const Duration(seconds: 4));
      return res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  /// Kirim citra ke backend. Melempar Exception bila gagal.
  static Future<Map<String, dynamic>> analyze({
    required Uint8List imageBytes,
    required String method,
    required String classifier,
  }) async {
    final base = await getBaseUrl();
    final req = http.MultipartRequest('POST', Uri.parse('$base/api/analyze'))
      ..fields['method'] = method
      ..fields['classifier'] = classifier
      ..files.add(
        http.MultipartFile.fromBytes(
          'file',
          imageBytes,
          filename: 'sample.png',
        ),
      );

    final streamed = await req.send().timeout(const Duration(seconds: 30));
    final resp = await http.Response.fromStream(streamed);
    final body = jsonDecode(resp.body);
    if (resp.statusCode != 200) {
      throw Exception(
        body is Map && body['error'] != null
            ? body['error'].toString()
            : 'Server membalas status ${resp.statusCode}',
      );
    }
    return Map<String, dynamic>.from(body as Map);
  }

  /// Jalankan keempat metode (B0, B1, B2, P1) untuk satu citra.
  static Future<Map<String, Map<String, dynamic>>> analyzeAllMethods({
    required Uint8List imageBytes,
    required String classifier,
  }) async {
    const methods = ['b0', 'b1', 'b2', 'p1'];
    final results = await Future.wait(
      methods.map(
        (m) =>
            analyze(imageBytes: imageBytes, method: m, classifier: classifier),
      ),
    );
    return {for (var i = 0; i < methods.length; i++) methods[i]: results[i]};
  }
}
