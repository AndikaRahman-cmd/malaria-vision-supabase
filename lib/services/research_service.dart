import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/app_config.dart';
import '../models/research_note.dart';
import 'dummy_store.dart';

/// Layanan CRUD dokumentasi penelitian khusus peran Peneliti (DESIGN.md 9.9 & 10).
class ResearchService {
  ResearchService._();

  static bool get _dummy => AppConfig.useDummyData;
  static SupabaseClient get _db => Supabase.instance.client;

  static final ValueNotifier<int> revision = ValueNotifier<int>(0);
  static void _bump() => revision.value++;

  static Future<List<ResearchNote>> fetchAll() async {
    if (_dummy) {
      return List<ResearchNote>.from(DummyStore.researchNotes);
    }
    final rows = await _db
        .from('research_notes')
        .select()
        .order('updated_at', ascending: false);
    return (rows as List)
        .map((r) => ResearchNote.fromMap(Map<String, dynamic>.from(r as Map)))
        .toList();
  }

  static Future<ResearchNote> create({
    required String title,
    required String category,
    required String summary,
    required String methodology,
    required String observation,
    String? linkedScanId,
    String? linkedSampleCode,
  }) async {
    final now = DateTime.now();
    if (_dummy) {
      await Future<void>.delayed(const Duration(milliseconds: 250));
      final note = ResearchNote(
        id: 'res-${now.microsecondsSinceEpoch}',
        userId: DummyStore.currentEmail ?? 'dummy',
        title: title.trim(),
        category: category.trim(),
        summary: summary.trim(),
        methodology: methodology.trim(),
        observation: observation.trim(),
        linkedScanId: linkedScanId,
        linkedSampleCode: linkedSampleCode,
        createdAt: now,
        updatedAt: now,
      );
      DummyStore.researchNotes.insert(0, note);
      _bump();
      return note;
    }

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
    if (_dummy) {
      for (final n in DummyStore.researchNotes) {
        if (n.id == id) {
          n.title = title.trim();
          n.category = category.trim();
          n.summary = summary.trim();
          n.methodology = methodology.trim();
          n.observation = observation.trim();
          n.linkedScanId = linkedScanId;
          n.linkedSampleCode = linkedSampleCode;
          n.updatedAt = DateTime.now();
        }
      }
      _bump();
      return;
    }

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

  static Future<void> delete(String id) async {
    if (_dummy) {
      DummyStore.researchNotes.removeWhere((n) => n.id == id);
      _bump();
      return;
    }
    await _db.from('research_notes').delete().eq('id', id);
    _bump();
  }
}
