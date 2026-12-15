import 'dart:typed_data';

import '../core/konstanta.dart';
import 'hasil_analisis.dart';

/// Satu baris riwayat scan yang tersimpan di tabel `scans` Supabase.
class ScanRecord {
  final String id;
  final String userId;
  String? sampleCode;
  String? notes;
  final String method; // p1
  final String classifier; // svm
  final String prediction; // Parasitized | Uninfected
  final double confidence;
  final String? maskStatus;
  final bool isProductionModel;
  final Map<String, dynamic> features;
  final Map<String, dynamic> timing;
  final String? imagePath;
  final String? maskPath;
  final DateTime createdAt;

  /// Signed URL (diisi oleh ScanService setelah query).
  String? imageUrl;
  String? maskUrl;

  /// Opsional bytes memori.
  Uint8List? imageBytes;
  Uint8List? maskBytes;

  ScanRecord({
    required this.id,
    required this.userId,
    required this.method,
    required this.classifier,
    required this.prediction,
    required this.confidence,
    required this.createdAt,
    this.sampleCode,
    this.notes,
    this.maskStatus,
    this.isProductionModel = false,
    Map<String, dynamic>? features,
    Map<String, dynamic>? timing,
    this.imagePath,
    this.maskPath,
    this.imageUrl,
    this.maskUrl,
    this.imageBytes,
    this.maskBytes,
  }) : features = Map<String, dynamic>.from(features ?? const {}),
       timing = Map<String, dynamic>.from(timing ?? const {});

  bool get isParasitized => prediction.toLowerCase() == 'parasitized';

  /// Skor margin Linear SVM yang disimpan di metadata JSONB `timing`.
  double? get decisionScore => (timing['decision_score'] as num?)?.toDouble();

  /// Kategori keyakinan margin SVM (`Tinggi` / `Sedang` / `Rendah...`).
  String? get confidenceLevel => timing['confidence_level']?.toString();

  /// Label aktual peneliti (`Parasitized` | `Uninfected` | `null` bila belum diverifikasi).
  String? get groundTruth {
    final v = timing['ground_truth']?.toString().trim();
    if (v == null || v.isEmpty) return null;
    return v;
  }

  set groundTruth(String? value) {
    final clean = (value == null || value.trim().isEmpty) ? null : value.trim();
    if (clean == null) {
      timing.remove('ground_truth');
    } else {
      timing['ground_truth'] = clean;
    }
  }

  /// Kontribusi Top-5 fitur Linear SVM (`w_i * z_i`) bila tersimpan.
  List<SvmFeatureContribution> get xaiTopFeatures {
    final raw = timing['xai_top_features'];
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map(
          (e) => SvmFeatureContribution.fromMap(Map<String, dynamic>.from(e)),
        )
        .toList();
  }

  factory ScanRecord.fromMap(Map<String, dynamic> m) {
    return ScanRecord(
      id: m['id'].toString(),
      userId: m['user_id'].toString(),
      sampleCode: m['sample_code'] as String?,
      notes: m['notes'] as String?,
      method: (m['method'] ?? 'p1').toString(),
      classifier: (m['classifier'] ?? 'svm').toString(),
      prediction: (m['prediction'] ?? 'Uninfected').toString(),
      confidence: (m['confidence'] as num?)?.toDouble() ?? 0,
      maskStatus: m['mask_status'] as String?,
      isProductionModel: (m['is_production_model'] as bool?) ?? false,
      features: Map<String, dynamic>.from((m['features'] as Map?) ?? const {}),
      timing: Map<String, dynamic>.from((m['timing'] as Map?) ?? const {}),
      imagePath: m['image_path'] as String?,
      maskPath: m['mask_path'] as String?,
      createdAt:
          DateTime.tryParse((m['created_at'] ?? '').toString())?.toLocal() ??
          DateTime.now(),
    );
  }
}

/// Metrik evaluasi pengujian lapangan dari rekaman yang sudah memiliki Ground Truth.
class EvaluationMetrics {
  final int tp; // Actual Parasitized, Pred Parasitized
  final int fp; // Actual Uninfected, Pred Parasitized
  final int fn; // Actual Parasitized, Pred Uninfected
  final int tn; // Actual Uninfected, Pred Uninfected

  const EvaluationMetrics({
    required this.tp,
    required this.fp,
    required this.fn,
    required this.tn,
  });

  int get totalVerified => tp + fp + fn + tn;

  double get accuracy =>
      totalVerified == 0 ? 0.0 : (tp + tn) / totalVerified * 100.0;

  double get precision => (tp + fp) == 0 ? 0.0 : tp / (tp + fp) * 100.0;

  double get recall => (tp + fn) == 0 ? 0.0 : tp / (tp + fn) * 100.0;

  double get f1Score {
    final p = precision;
    final r = recall;
    return (p + r) == 0 ? 0.0 : 2.0 * p * r / (p + r);
  }

  factory EvaluationMetrics.fromRecords(List<ScanRecord> records) {
    var tp = 0;
    var fp = 0;
    var fn = 0;
    var tn = 0;
    for (final r in records) {
      final gt = r.groundTruth?.toLowerCase();
      if (gt == null) continue;
      final actualPos = gt == 'parasitized';
      final predPos = r.isParasitized;
      if (actualPos && predPos) {
        tp++;
      } else if (!actualPos && predPos) {
        fp++;
      } else if (actualPos && !predPos) {
        fn++;
      } else {
        tn++;
      }
    }
    return EvaluationMetrics(tp: tp, fp: fp, fn: fn, tn: tn);
  }
}

/// Menyusun ekspor CSV lengkap untuk pengolahan lanjutan di Excel/SPSS/Python.
String buildScansCsv(List<ScanRecord> records, {bool anonymize = false}) {
  // Kumpulkan semua kunci fitur secara konsisten dari seluruh rekaman.
  final featureKeys = <String>{};
  for (final r in records) {
    for (final groupName in const ['shape', 'color', 'texture']) {
      final group = r.features[groupName];
      if (group is Map) {
        for (final k in group.keys) {
          featureKeys.add('$groupName.$k');
        }
      }
    }
  }
  final sortedFeatures = featureKeys.toList()..sort();

  String esc(Object? v) {
    final s = (v ?? '').toString();
    if (s.contains(',') || s.contains('"') || s.contains('\n')) {
      return '"${s.replaceAll('"', '""')}"';
    }
    return s;
  }

  final headers = <String>[
    if (!anonymize) 'id',
    'sample_code',
    'created_at',
    'method',
    'classifier',
    'prediction',
    'ground_truth',
    'confidence_pct',
    'decision_score',
    'confidence_level',
    'mask_status',
    'is_production_model',
    'total_ms',
    'notes',
    ...sortedFeatures,
  ];

  final lines = <String>[headers.map(esc).join(',')];

  for (var i = 0; i < records.length; i++) {
    final r = records[i];
    final row = <Object?>[
      if (!anonymize) r.id,
      anonymize ? 'ANON-${i + 1}' : (r.sampleCode ?? ''),
      r.createdAt.toIso8601String(),
      r.method,
      r.classifier,
      r.prediction,
      r.groundTruth ?? '',
      r.confidence.toStringAsFixed(2),
      r.decisionScore?.toStringAsFixed(4) ?? '',
      r.confidenceLevel ?? '',
      r.maskStatus ?? '',
      r.isProductionModel,
      r.timing['total_ms'] ?? '',
      anonymize ? '' : (r.notes ?? ''),
    ];

    for (final fk in sortedFeatures) {
      final parts = fk.split('.');
      final group = r.features[parts[0]];
      final val = group is Map ? group[parts[1]] : null;
      row.add(val ?? '');
    }

    lines.add(row.map(esc).join(','));
  }

  return lines.join('\n');
}

/// Profil pengguna dari tabel `profiles`.
class UserProfile {
  final String id;
  final String fullName;
  final String role;

  const UserProfile({
    required this.id,
    required this.fullName,
    required this.role,
  });

  bool get isResearcher => true;

  String get normalizedRole => AppConstants.roleResearcher;

  String get firstName {
    final trimmed = fullName.trim();
    if (trimmed.isEmpty) return 'Pengguna';
    return trimmed.split(RegExp(r'\s+')).first;
  }

  String get initials {
    final parts = fullName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'CM';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  factory UserProfile.fromMap(Map<String, dynamic> m) {
    final rawRole = (m['role'] ?? AppConstants.roleResearcher).toString();
    final mappedRole = rawRole == 'Tenaga Medis'
        ? AppConstants.roleResearcher
        : rawRole;
    return UserProfile(
      id: m['id'].toString(),
      fullName: (m['full_name'] ?? '').toString(),
      role: mappedRole,
    );
  }
}

String formatDateTime(DateTime d) {
  const bulan = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];
  String two(int n) => n.toString().padLeft(2, '0');
  return '${d.day} ${bulan[d.month - 1]} ${d.year} • ${two(d.hour)}:${two(d.minute)}';
}

String formatDateShort(DateTime d) {
  const bulan = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];
  return '${d.day} ${bulan[d.month - 1]} ${d.year}';
}
