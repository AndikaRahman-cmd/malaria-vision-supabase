import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/app_config.dart';
import '../models/scan_record.dart';
import 'dummy_store.dart';

/// Riwayat scan. Mode dummy: disimpan di memori. Mode Supabase: tabel `scans` + Storage.
class ScanService {
  ScanService._();

  static bool get _dummy => AppConfig.useDummyData;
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
    if (_dummy) {
      await Future<void>.delayed(const Duration(milliseconds: 400));
      final rec = DummyStore.addScan(
        imageBytes: imageBytes,
        maskBytes: maskBytes,
        backendResponse: backendResponse,
        method: method,
        classifier: classifier,
        sampleCode: sampleCode,
        notes: notes,
      );
      _bump();
      return rec;
    }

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
    if (_dummy) {
      return DummyStore.scans.take(limit).toList();
    }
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
    if (_dummy) {
      return DummyStore.scans
          .map(
            (r) => {
              'prediction': r.prediction,
              'method': r.method,
              'confidence': r.confidence,
              'created_at': r.createdAt.toIso8601String(),
            },
          )
          .toList();
    }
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
    if (_dummy) {
      for (final r in DummyStore.scans) {
        if (r.id == id) {
          r.sampleCode = code;
          r.notes = note;
        }
      }
      _bump();
      return;
    }
    await _db
        .from('scans')
        .update({'sample_code': code, 'notes': note})
        .eq('id', id);
    _bump();
  }

  static Future<void> delete(ScanRecord r) async {
    if (_dummy) {
      DummyStore.scans.removeWhere((x) => x.id == r.id);
      _bump();
      return;
    }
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
