import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/app_config.dart';
import '../models/patient.dart';
import 'dummy_store.dart';

/// CRUD data pasien.
///   C = create()   R = fetchAll()   U = update()   D = delete()
/// Mode dummy: data di memori (DummyStore). Mode Supabase: tabel `patients`.
class PatientService {
  PatientService._();

  static bool get _dummy => AppConfig.useDummyData;
  static SupabaseClient get _db => Supabase.instance.client;

  /// Naik tiap ada perubahan agar layar daftar memuat ulang otomatis.
  static final ValueNotifier<int> revision = ValueNotifier<int>(0);
  static void _bump() => revision.value++;

  static String? _clean(String? v) =>
      (v == null || v.trim().isEmpty) ? null : v.trim();

  // ---------------- READ ----------------
  static Future<List<Patient>> fetchAll() async {
    if (_dummy) return List<Patient>.of(DummyStore.patients);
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
    if (_dummy) {
      await Future<void>.delayed(const Duration(milliseconds: 300));
      _ensureUniqueDummy(medicalRecordNo, null);
      final p = Patient(
        id: 'dummy-p-${DateTime.now().microsecondsSinceEpoch}',
        userId: DummyStore.currentEmail ?? 'dummy',
        medicalRecordNo: medicalRecordNo.trim(),
        fullName: fullName.trim(),
        age: age,
        gender: gender,
        complaint: _clean(complaint),
        createdAt: DateTime.now(),
      );
      DummyStore.patients.insert(0, p);
      _bump();
      return p;
    }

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
    if (_dummy) {
      await Future<void>.delayed(const Duration(milliseconds: 300));
      _ensureUniqueDummy(medicalRecordNo, id);
      for (final p in DummyStore.patients) {
        if (p.id == id) {
          p.medicalRecordNo = medicalRecordNo.trim();
          p.fullName = fullName.trim();
          p.age = age;
          p.gender = gender;
          p.complaint = _clean(complaint);
        }
      }
      _bump();
      return;
    }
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
    if (_dummy) {
      DummyStore.patients.removeWhere((p) => p.id == id);
      _bump();
      return;
    }
    await _db.from('patients').delete().eq('id', id);
    _bump();
  }

  // ---------------- helper ----------------
  static void _ensureUniqueDummy(String rm, String? exceptId) {
    final key = rm.trim().toLowerCase();
    final dup = DummyStore.patients.any(
      (p) => p.id != exceptId && p.medicalRecordNo.toLowerCase() == key,
    );
    if (dup) throw Exception('Nomor RM sudah dipakai pasien lain.');
  }

  static String _friendly(PostgrestException e) {
    if (e.code == '23505') return 'Nomor RM sudah dipakai pasien lain.';
    return e.message;
  }
}
