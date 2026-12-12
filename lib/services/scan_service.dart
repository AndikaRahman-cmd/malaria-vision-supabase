import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/app_config.dart';
import '../models/scan_record.dart';

/// Riwayat scan: tabel `scans` + Supabase Storage.
class ScanService {
  ScanService._();

  static SupabaseClient get _db => Supabase.instance.client;

  /// Naik setiap kali ada perubahan data agar Beranda & Riwayat memuat ulang.
  static final ValueNotifier<int> revision = ValueNotifier<int>(0);
  static void _bump() => revision.value++;

  static Future<ScanRecord> save({
    required Uint8List imageBytes,
    required Uint8List? maskBytes,
    required Map<String, dynamic> backendResponse,
    required String method,
    required String classifier,
    String? sampleCode,
    String? notes,
  }) async {

    final user = _db.auth.currentUser;
    if (user == null)
      throw Exception('Sesi login berakhir. Silakan login ulang.');

    final stamp = DateTime.now().millisecondsSinceEpoch;
    final storage = _db.storage.from(AppConfig.storageBucket);

    // Deteksi format asli dari magic bytes (kamera biasanya JPEG, galeri bisa PNG).
    final isJpeg =
        imageBytes.length > 2 && imageBytes[0] == 0xFF && imageBytes[1] == 0xD8;
    final ext = isJpeg ? 'jpg' : 'png';
    final imagePath = '${user.id}/${stamp}_image.$ext';
    await storage.uploadBinary(
      imagePath,
      imageBytes,
      fileOptions: FileOptions(
        contentType: isJpeg ? 'image/jpeg' : 'image/png',
        upsert: true,
      ),
    );

    String? maskPath;
    if (maskBytes != null) {
      maskPath = '${user.id}/${stamp}_mask.png';
      await storage.uploadBinary(
        maskPath,
        maskBytes,
        fileOptions: const FileOptions(contentType: 'image/png', upsert: true),
      );
    }

    final row = await _db
        .from('scans')
        .insert({
          'user_id': user.id,
          'sample_code': (sampleCode == null || sampleCode.trim().isEmpty)
              ? null
              : sampleCode.trim(),
          'notes': (notes == null || notes.trim().isEmpty)
              ? null
              : notes.trim(),
          'method': method,
          'classifier': classifier,
          'prediction': backendResponse['prediction'],
          'confidence': backendResponse['confidence'],
          'mask_status': backendResponse['mask_status'],
          'is_production_model':
              backendResponse['is_production_model'] ?? false,
          'features': backendResponse['features'] ?? {},
          'timing': backendResponse['timing'] ?? {},
          'image_path': imagePath,
          'mask_path': maskPath,
        })
        .select()
        .single();

    _bump();
    return ScanRecord.fromMap(row);
  }

  static Future<List<ScanRecord>> fetchHistory({int limit = 100}) async {
    final rows = await _db
        .from('scans')
        .select()
        .order('created_at', ascending: false)
        .limit(limit);
    final list = (rows as List)
        .map((r) => ScanRecord.fromMap(Map<String, dynamic>.from(r as Map)))
        .toList();
    await Future.wait(list.map(_attachUrls));
    return list;
  }

  /// Ringan: hanya kolom untuk statistik dashboard.
  static Future<List<Map<String, dynamic>>> fetchStatsRows() async {
    final rows = await _db
        .from('scans')
        .select('prediction, method, confidence, created_at')
        .order('created_at', ascending: false)
        .limit(1000);
    return (rows as List)
        .map((r) => Map<String, dynamic>.from(r as Map))
        .toList();
  }

  static Future<void> _attachUrls(ScanRecord r) async {
    final storage = _db.storage.from(AppConfig.storageBucket);
    try {
      if (r.imagePath != null)
        r.imageUrl = await storage.createSignedUrl(r.imagePath!, 3600);
      if (r.maskPath != null)
        r.maskUrl = await storage.createSignedUrl(r.maskPath!, 3600);
    } catch (_) {
      // Biarkan null; UI menampilkan placeholder.
    }
  }

  static Future<void> updateNotes(
    String id, {
    String? sampleCode,
    String? notes,
  }) async {
    final code = (sampleCode == null || sampleCode.trim().isEmpty)
        ? null
        : sampleCode.trim();
    final note = (notes == null || notes.trim().isEmpty) ? null : notes.trim();
    await _db
        .from('scans')
        .update({'sample_code': code, 'notes': note})
        .eq('id', id);
    _bump();
  }

  static Future<void> delete(ScanRecord r) async {
    final paths = [
      if (r.imagePath != null) r.imagePath!,
      if (r.maskPath != null) r.maskPath!,
    ];
    if (paths.isNotEmpty) {
      try {
        await _db.storage.from(AppConfig.storageBucket).remove(paths);
      } catch (_) {}
    }
    await _db.from('scans').delete().eq('id', r.id);
    _bump();
  }
}
