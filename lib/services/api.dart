import 'dart:convert';
import 'dart:io' show Platform;
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// Exception untuk error HTTP yang dikirim langsung oleh server API (4xx/5xx).
class ApiServerException implements Exception {
  final String message;
  final int? statusCode;
  final String? code;

  const ApiServerException(this.message, {this.statusCode, this.code});

  bool get isInvalidMalariaImage =>
      code == 'INVALID_MALARIA_IMAGE' || statusCode == 422;

  @override
  String toString() => message;
}

/// Informasi status kesehatan server FastAPI (`GET /health`).
class ApiHealthInfo {
  final bool online;
  final String baseUrl;
  final String pipeline;
  final int nFeatures;
  final List<String> classes;
  final Map<String, dynamic> bestParams;
  final Map<String, dynamic> trainedVersions;
  final String? runtimeSklearnVersion;

  const ApiHealthInfo({
    required this.online,
    required this.baseUrl,
    this.pipeline = 'P1 + SVM',
    this.nFeatures = 46,
    this.classes = const ['Uninfected', 'Parasitized'],
    this.bestParams = const {},
    this.trainedVersions = const {},
    this.runtimeSklearnVersion,
  });

  String get summaryLabel =>
      online ? 'Online ($pipeline, $nFeatures fitur)' : 'Server Offline';
}

/// Klien REST untuk backend FastAPI Malaria (`P1 + SVM`, port 8000).
///
/// Mendukung langsung API dari folder `malaria-api` maupun `backend/` proyek ini:
/// - `GET /health`
/// - `POST /predict?include_visual=true`
class ApiService {
  ApiService._();

  static const String _prefKey = 'malaria_api_base_url';

  /// Opsional override via `--dart-define=API_BASE_URL=http://192.168.x.x:8000`.
  static const String _envBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: '',
  );

  static String get defaultBaseUrl {
    if (_envBaseUrl.trim().isNotEmpty) {
      return _normalizeUrl(_envBaseUrl);
    }
    if (kIsWeb) return 'http://localhost:8000';
    if (Platform.isAndroid) return 'http://10.0.2.2:8000';
    return 'http://localhost:8000';
  }

  static String _normalizeUrl(String url) {
    var clean = url.trim();
    while (clean.endsWith('/')) {
      clean = clean.substring(0, clean.length - 1);
    }
    return clean;
  }

  static Future<String> getBaseUrl() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_prefKey);
    if (saved == null || saved.trim().isEmpty) {
      return defaultBaseUrl;
    }
    return _normalizeUrl(saved);
  }

  static Future<void> setBaseUrl(String url) async {
    final prefs = await SharedPreferences.getInstance();
    final clean = _normalizeUrl(url);
    if (clean.isEmpty) {
      await prefs.remove(_prefKey);
    } else {
      await prefs.setString(_prefKey, clean);
    }
  }

  static Future<void> resetBaseUrl() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefKey);
  }

  /// Cek status server dan ambil metadata model dari `GET /health`.
  static Future<ApiHealthInfo> fetchHealth({String? overrideBaseUrl}) async {
    final base = overrideBaseUrl != null && overrideBaseUrl.trim().isNotEmpty
        ? _normalizeUrl(overrideBaseUrl)
        : await getBaseUrl();
    try {
      final res = await http
          .get(Uri.parse('$base/health'))
          .timeout(const Duration(seconds: 4));
      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body);
        if (decoded is Map) {
          final map = Map<String, dynamic>.from(decoded);
          final rawClasses = map['classes'];
          return ApiHealthInfo(
            online: true,
            baseUrl: base,
            pipeline: (map['pipeline'] ?? 'P1 + SVM').toString(),
            nFeatures: (map['n_features'] as num?)?.toInt() ?? 46,
            classes: rawClasses is List
                ? rawClasses.map((e) => e.toString()).toList()
                : const ['Uninfected', 'Parasitized'],
            bestParams: Map<String, dynamic>.from(
              (map['best_params'] as Map?) ?? const {},
            ),
            trainedVersions: Map<String, dynamic>.from(
              (map['trained_versions'] as Map?) ?? const {},
            ),
            runtimeSklearnVersion: map['runtime_sklearn_version']?.toString(),
          );
        }
        return ApiHealthInfo(online: true, baseUrl: base);
      }
      return ApiHealthInfo(online: false, baseUrl: base);
    } catch (_) {
      return ApiHealthInfo(online: false, baseUrl: base);
    }
  }

  static Future<bool> isOnline() async {
    final info = await fetchHealth();
    return info.online;
  }

  /// Konversi jarak margin `decision_function` SVM menjadi persentase 50.0-99.9%.
  static double confidenceFromDecisionScore(double score) {
    final mag = score.abs().clamp(0.0, 20.0);
    final pct = (1.0 / (1.0 + math.exp(-mag))) * 100.0;
    return double.parse(pct.clamp(50.0, 99.9).toStringAsFixed(2));
  }

  /// Decode gambar PNG base64 baik dengan maupun tanpa awalan `data:image/png;base64,`.
  static Uint8List? decodeBase64Image(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    try {
      final cleaned = raw.contains(',') ? raw.split(',').last.trim() : raw.trim();
      if (cleaned.isEmpty) return null;
      return base64Decode(cleaned);
    } catch (_) {
      return null;
    }
  }

  /// Kirim citra sel darah ke `POST /predict` (model tunggal `P1 + SVM`).
  static Future<Map<String, dynamic>> predict({
    required Uint8List imageBytes,
    String filename = 'sample.png',
    bool includeVisual = true,
  }) async {
    final base = await getBaseUrl();
    final uri = Uri.parse('$base/predict').replace(
      queryParameters: {
        'include_visual': includeVisual ? 'true' : 'false',
      },
    );

    final req = http.MultipartRequest('POST', uri)
      ..files.add(
        http.MultipartFile.fromBytes(
          'file',
          imageBytes,
          filename: filename.trim().isEmpty ? 'sample.png' : filename,
        ),
      );

    final streamed = await req.send().timeout(const Duration(seconds: 30));
    final resp = await http.Response.fromStream(streamed);

    dynamic body;
    try {
      body = jsonDecode(resp.body);
    } catch (_) {
      body = null;
    }

    if (resp.statusCode != 200) {
      String message = 'Server membalas status ${resp.statusCode}';
      String? code;
      if (body is Map) {
        final detail = body['detail'];
        if (detail is Map) {
          if (detail['message'] != null) {
            message = detail['message'].toString();
          }
          if (detail['code'] != null) {
            code = detail['code'].toString();
          }
        } else if (detail != null) {
          message = detail.toString();
        } else if (body['error'] != null) {
          message = body['error'].toString();
        }
      }
      throw ApiServerException(
        message,
        statusCode: resp.statusCode,
        code: code,
      );
    }

    if (body is! Map) {
      throw const ApiServerException('Format respons server tidak valid.');
    }
    return normalizePredictResponse(Map<String, dynamic>.from(body));
  }

  /// Menyamakan struktur respons baik dari `D:\Tugas kuliah\malaria-api` asli
  /// maupun `backend/app.py` agar siap dipakai UI dan tabel `scans` Supabase.
  static Map<String, dynamic> normalizePredictResponse(
    Map<String, dynamic> raw,
  ) {
    final maskQc = Map<String, dynamic>.from(
      (raw['mask_qc'] as Map?) ?? const {},
    );
    final visuals = Map<String, dynamic>.from(
      (raw['visuals'] as Map?) ?? const {},
    );

    final decisionScore = (raw['decision_score'] as num?)?.toDouble();
    final rawConfidence = (raw['confidence'] as num?)?.toDouble();
    final confidence = rawConfidence ??
        (decisionScore != null
            ? confidenceFromDecisionScore(decisionScore)
            : 50.0);

    final segFailed = maskQc['seg_failed'] == true;
    final maskStatus = (raw['mask_status']?.toString().trim().isNotEmpty == true)
        ? raw['mask_status'].toString()
        : (segFailed
              ? 'Fallback Seluruh Citra (Segmentasi P1 Gagal)'
              : 'Optimal / Stabil (K-Means P1)');

    final rawFeatures = Map<String, dynamic>.from(
      (raw['features'] as Map?) ?? const {},
    );
    final hasDetailedFeatures =
        rawFeatures['color'] is Map &&
        (rawFeatures['color'] as Map).isNotEmpty &&
        rawFeatures['texture'] is Map &&
        (rawFeatures['texture'] as Map).isNotEmpty;

    final features = hasDetailedFeatures
        ? rawFeatures
        : <String, dynamic>{
            'shape': <String, dynamic>{
              if (maskQc['shape_area_ratio'] != null)
                'area_ratio': maskQc['shape_area_ratio'],
              if (maskQc['shape_circularity'] != null)
                'circularity': maskQc['shape_circularity'],
            },
          };

    final rawTiming = Map<String, dynamic>.from(
      (raw['timing'] as Map?) ?? const {},
    );
    final inferenceMs = (raw['inference_ms'] as num?)?.toDouble() ?? 0.0;
    final timing = rawTiming.isNotEmpty
        ? rawTiming
        : <String, dynamic>{
            'preprocessing_ms': 0,
            'feature_extraction_ms': 0,
            'inference_ms': inferenceMs,
            'total_ms': inferenceMs,
          };

    final maskBase64 =
        (visuals['mask_p1_png'] as String?) ?? (raw['mask_base64'] as String?);
    final rawXai = raw['xai_top_features'];
    final xaiTopFeatures = rawXai is List
        ? rawXai
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList()
        : const <Map<String, dynamic>>[];

    return <String, dynamic>{
      ...raw,
      'method': 'p1',
      'classifier': 'svm',
      'prediction': (raw['prediction'] ?? 'Uninfected').toString(),
      'confidence': confidence,
      'decision_score': decisionScore,
      'confidence_level': raw['confidence_level']?.toString(),
      'mask_status': maskStatus,
      'mask_base64': maskBase64,
      'visuals': visuals,
      'mask_qc': maskQc,
      'features': features,
      'xai_top_features': xaiTopFeatures,
      'has_detailed_features': hasDetailedFeatures,
      'timing': timing,
      'is_production_model': raw['is_production_model'] ?? true,
      'n_features': (raw['n_features'] as num?)?.toInt() ?? 46,
    };
  }
}
