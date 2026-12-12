import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/patient.dart';

/// CRUD data pasien.
///   C = create()   R = fetchAll()   U = update()   D = delete()
/// Data disimpan di tabel `patients` (Supabase).
class PatientService {
  PatientService._();

  static SupabaseClient get _db => Supabase.instance.client;

  /// Naik tiap ada perubahan agar layar daftar memuat ulang otomatis.
  static final ValueNotifier<int> revision = ValueNotifier<int>(0);
  static void _bump() => revision.value++;

  static String? _clean(String? v) =>
      (v == null || v.trim().isEmpty) ? null : v.trim();

  // ---------------- READ ----------------
  static Future<List<Patient>> fetchAll() async {
    final rows = await _db
        .from('patients')
        .select()
        .order('created_at', ascending: false);
    return (rows as List)
        .map((r) => Patient.fromMap(Map<String, dynamic>.from(r as Map)))
        .toList();
  }

  // ---------------- CREATE ----------------
  static Future<Patient> create({
    required String medicalRecordNo,
    required String fullName,
    required int age,
    required String gender,
    String? complaint,
  }) async {

    final user = _db.auth.currentUser;
    if (user == null)
      throw Exception('Sesi login berakhir. Silakan login ulang.');
    try {
      final row = await _db
          .from('patients')
          .insert({
            'user_id': user.id,
            'medical_record_no': medicalRecordNo.trim(),
            'full_name': fullName.trim(),
            'age': age,
            'gender': gender,
            'complaint': _clean(complaint),
          })
          .select()
          .single();
      _bump();
      return Patient.fromMap(row);
    } on PostgrestException catch (e) {
      throw Exception(_friendly(e));
    }
  }

  // ---------------- UPDATE ----------------
  static Future<void> update({
    required String id,
    required String medicalRecordNo,
    required String fullName,
    required int age,
    required String gender,
    String? complaint,
  }) async {
    try {
      await _db
          .from('patients')
          .update({
            'medical_record_no': medicalRecordNo.trim(),
            'full_name': fullName.trim(),
            'age': age,
            'gender': gender,
            'complaint': _clean(complaint),
          })
          .eq('id', id);
      _bump();
    } on PostgrestException catch (e) {
      throw Exception(_friendly(e));
    }
  }

  // ---------------- DELETE ----------------
  static Future<void> delete(String id) async {
    await _db.from('patients').delete().eq('id', id);
    _bump();
  }

  // ---------------- helper ----------------
  static String _friendly(PostgrestException e) {
    if (e.code == '23505') return 'Nomor RM sudah dipakai pasien lain.';
    return e.message;
  }
}
