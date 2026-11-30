import 'dart:typed_data';

import '../core/constants/app_constants.dart';

/// Satu baris riwayat scan yang tersimpan di tabel `scans` Supabase.
class ScanRecord {
  final String id;
  final String userId;
  String? sampleCode;
  String? notes;
  final String method; // b0 | b1 | b2 | p1
  final String classifier; // svm | knn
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

  /// Dipakai mode dummy (gambar disimpan di memori, bukan di Storage).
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
    this.features = const {},
    this.timing = const {},
    this.imagePath,
    this.maskPath,
    this.imageUrl,
    this.maskUrl,
    this.imageBytes,
    this.maskBytes,
  });

  bool get isParasitized => prediction.toLowerCase() == 'parasitized';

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

  bool get isResearcher =>
      role.toLowerCase().contains('peneliti') ||
      role.toLowerCase().contains('research');

  String get normalizedRole =>
      isResearcher ? AppConstants.roleResearcher : AppConstants.rolePublic;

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
    final rawRole = (m['role'] ?? AppConstants.rolePublic).toString();
    // Map legacy 'Tenaga Medis' role cleanly to Peneliti so existing accounts keep clinical access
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
