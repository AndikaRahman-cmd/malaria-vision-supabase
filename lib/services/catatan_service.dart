import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/catatan.dart';

/// Layanan CRUD dokumentasi penelitian khusus peran Peneliti (DESIGN.md 9.9 & 10).
class ResearchService {
  ResearchService._();

  static SupabaseClient get _db => Supabase.instance.client;

  static final ValueNotifier<int> revision = ValueNotifier<int>(0);
  static void _bump() => revision.value++;

  // ==================== [CRUD - READ] ====================
  // Ambil seluruh catatan riset milik peneliti dari tabel `research_notes`.
  static Future<List<ResearchNote>> fetchAll() async {
    final rows = await _db
        .from('research_notes')
        .select()
        .order('updated_at', ascending: false);
    return (rows as List)
        .map((r) => ResearchNote.fromMap(Map<String, dynamic>.from(r as Map)))
        .toList();
  }

  // ==================== [CRUD - CREATE] ====================
  // Tambah catatan riset baru ke tabel `research_notes`.
  static Future<ResearchNote> create({
    required String title,
    required String category,
    required String summary,
    required String methodology,
    required String observation,
    String? linkedScanId,
    String? linkedSampleCode,
  }) async {
    final user = _db.auth.currentUser;
    if (user == null) {
      throw Exception('Sesi login berakhir. Silakan masuk kembali.');
    }
    final row = await _db
        .from('research_notes')
        .insert({
          'user_id': user.id,
          'title': title.trim(),
          'category': category.trim(),
          'summary': summary.trim(),
          'methodology': methodology.trim(),
          'observation': observation.trim(),
          'linked_scan_id': linkedScanId,
          'linked_sample_code': linkedSampleCode,
        })
        .select()
        .single();
    _bump();
    return ResearchNote.fromMap(row);
  }

  // ==================== [CRUD - UPDATE] ====================
  // Ubah isi catatan riset yang sudah ada berdasarkan `id`.
  static Future<void> update({
    required String id,
    required String title,
    required String category,
    required String summary,
    required String methodology,
    required String observation,
    String? linkedScanId,
    String? linkedSampleCode,
  }) async {

    await _db
        .from('research_notes')
        .update({
          'title': title.trim(),
          'category': category.trim(),
          'summary': summary.trim(),
          'methodology': methodology.trim(),
          'observation': observation.trim(),
          'linked_scan_id': linkedScanId,
          'linked_sample_code': linkedSampleCode,
          'updated_at': DateTime.now().toIso8601String(),
        })
        .eq('id', id);
    _bump();
  }

  // ==================== [CRUD - DELETE] ====================
  // Hapus catatan riset dari tabel `research_notes` berdasarkan `id`.
  static Future<void> delete(String id) async {
    await _db.from('research_notes').delete().eq('id', id);
    _bump();
  }
}
