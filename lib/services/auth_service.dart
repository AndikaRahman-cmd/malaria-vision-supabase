import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/app_config.dart';
import '../models/scan_record.dart';
import 'dummy_store.dart';

/// Autentikasi & profil. Otomatis memakai DummyStore bila mode dummy aktif,
/// atau Supabase bila `--dart-define=USE_DUMMY=false`.
class AuthService {
  AuthService._();

  static bool get _dummy => AppConfig.useDummyData;
  static SupabaseClient get _db => Supabase.instance.client;

  static String? get currentEmail =>
      _dummy ? DummyStore.currentEmail : _db.auth.currentUser?.email;

  // Hanya dipakai mode Supabase.
  static Session? get currentSession => _db.auth.currentSession;
  static Stream<AuthState> get authChanges => _db.auth.onAuthStateChange;

  static Future<void> signIn({
    required String email,
    required String password,
  }) async {
    if (_dummy) {
      await Future<void>.delayed(const Duration(milliseconds: 500));
      DummyStore.signIn(email, password);
      return;
    }
    try {
      await _db.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
    } on AuthException catch (e) {
      throw Exception(_translate(e.message));
    }
  }

  /// true bila sesi langsung aktif, false bila perlu konfirmasi email.
  static Future<bool> signUp({
    required String fullName,
    required String email,
    required String password,
    required String role,
  }) async {
    if (_dummy) {
      await Future<void>.delayed(const Duration(milliseconds: 600));
      DummyStore.signUp(fullName, email, password, role);
      return true;
    }
    try {
      final res = await _db.auth.signUp(
        email: email.trim(),
        password: password,
        data: {'full_name': fullName.trim(), 'role': role},
      );
      return res.session != null;
    } on AuthException catch (e) {
      throw Exception(_translate(e.message));
    }
  }

  static Future<void> signOut() async {
    if (_dummy) {
      DummyStore.signOut();
      return;
    }
    await _db.auth.signOut();
  }

  static Future<void> sendPasswordReset(String email) async {
    if (_dummy) {
      await Future<void>.delayed(const Duration(milliseconds: 400));
      return;
    }
    try {
      await _db.auth.resetPasswordForEmail(email.trim());
    } on AuthException catch (e) {
      throw Exception(_translate(e.message));
    }
  }

  static Future<void> updatePassword(String newPassword) async {
    if (_dummy) {
      DummyStore.updatePassword(newPassword);
      return;
    }
    try {
      await _db.auth.updateUser(UserAttributes(password: newPassword));
    } on AuthException catch (e) {
      throw Exception(_translate(e.message));
    }
  }

  static Future<UserProfile?> fetchProfile() async {
    if (_dummy) return DummyStore.profile();
    final user = _db.auth.currentUser;
    if (user == null) return null;
    final row = await _db
        .from('profiles')
        .select()
        .eq('id', user.id)
        .maybeSingle();
    if (row == null) {
      final meta = user.userMetadata ?? {};
      return UserProfile(
        id: user.id,
        fullName: (meta['full_name'] ?? user.email ?? '').toString(),
        role: (meta['role'] ?? 'Tenaga Medis').toString(),
      );
    }
    return UserProfile.fromMap(row);
  }

  static Future<void> updateProfile({
    required String fullName,
    required String role,
  }) async {
    if (_dummy) {
      DummyStore.updateProfile(fullName, role);
      return;
    }
    final user = _db.auth.currentUser;
    if (user == null) return;
    await _db.from('profiles').upsert({
      'id': user.id,
      'full_name': fullName.trim(),
      'role': role,
    });
  }

  static String _translate(String msg) {
    final m = msg.toLowerCase();
    if (m.contains('invalid login credentials'))
      return 'Email atau password salah.';
    if (m.contains('already registered') ||
        m.contains('already been registered')) {
      return 'Email sudah terdaftar. Silakan login.';
    }
    if (m.contains('email not confirmed')) {
      return 'Email belum dikonfirmasi. Cek kotak masuk emailmu.';
    }
    if (m.contains('password should be at least'))
      return 'Password minimal 6 karakter.';
    if (m.contains('rate limit'))
      return 'Terlalu banyak percobaan. Coba lagi beberapa menit lagi.';
    if (m.contains('network') || m.contains('socket'))
      return 'Tidak ada koneksi internet.';
    return msg;
  }
}
