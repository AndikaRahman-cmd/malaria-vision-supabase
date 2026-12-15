import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/konstanta.dart';
import '../models/riwayat_scan.dart';

/// Autentikasi & profil peneliti (Supabase Auth + tabel `profiles`).
class AuthService {
  AuthService._();

  static SupabaseClient get _db => Supabase.instance.client;

  static final ValueNotifier<int> profileRevision = ValueNotifier<int>(0);
  static void _bumpProfile() => profileRevision.value++;

  static String? get currentEmail => _db.auth.currentUser?.email;

  static Session? get currentSession => _db.auth.currentSession;
  static Stream<AuthState> get authChanges => _db.auth.onAuthStateChange;

  // ==================== [AUTH - LOGIN] ====================
  static Future<void> signIn({
    required String email,
    required String password,
  }) async {
    try {
      await _db.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
      _bumpProfile();
    } on AuthException catch (e) {
      throw Exception(_translate(e.message));
    }
  }

  // ==================== [CRUD - CREATE AKUN / REGISTER] ====================
  /// true bila sesi langsung aktif, false bila perlu konfirmasi email.
  static Future<bool> signUp({
    required String fullName,
    required String email,
    required String password,
    String role = AppConstants.roleResearcher,
  }) async {
    try {
      final res = await _db.auth.signUp(
        email: email.trim(),
        password: password,
        data: {
          'full_name': fullName.trim(),
          'role': AppConstants.roleResearcher,
        },
      );
      _bumpProfile();
      return res.session != null;
    } on AuthException catch (e) {
      throw Exception(_translate(e.message));
    }
  }

  static Future<void> signOut() async {
    await _db.auth.signOut();
    _bumpProfile();
  }

  static Future<void> sendPasswordReset(String email) async {
    try {
      await _db.auth.resetPasswordForEmail(email.trim());
    } on AuthException catch (e) {
      throw Exception(_translate(e.message));
    }
  }

  // ==================== [CRUD - UPDATE PASSWORD] ====================
  static Future<void> updatePassword(String newPassword) async {
    try {
      await _db.auth.updateUser(UserAttributes(password: newPassword));
    } on AuthException catch (e) {
      throw Exception(_translate(e.message));
    }
  }

  // ==================== [CRUD - READ PROFIL] ====================
  // Ambil data profil peneliti dari tabel `profiles`.
  static Future<UserProfile?> fetchProfile() async {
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
        role: AppConstants.roleResearcher,
      );
    }
    return UserProfile.fromMap(row);
  }

  // ==================== [CRUD - UPDATE PROFIL] ====================
  // Perbarui nama profil peneliti pada tabel `profiles`.
  static Future<void> updateProfile({
    required String fullName,
    String role = AppConstants.roleResearcher,
  }) async {
    final user = _db.auth.currentUser;
    if (user == null) return;
    await _db.from('profiles').upsert({
      'id': user.id,
      'full_name': fullName.trim(),
      'role': AppConstants.roleResearcher,
    });
    _bumpProfile();
  }

  static String _translate(String msg) {
    final m = msg.toLowerCase();
    if (m.contains('invalid login credentials')) {
      return 'Email atau kata sandi tidak sesuai.';
    }
    if (m.contains('already registered') ||
        m.contains('already been registered')) {
      return 'Email sudah terdaftar. Silakan masuk.';
    }
    if (m.contains('email not confirmed')) {
      return 'Email belum dikonfirmasi. Periksa kotak masuk email Anda.';
    }
    if (m.contains('password should be at least')) {
      return 'Kata sandi minimal 6 karakter.';
    }
    if (m.contains('rate limit')) {
      return 'Terlalu banyak percobaan. Coba lagi beberapa menit lagi.';
    }
    if (m.contains('network') || m.contains('socket')) {
      return 'Tidak ada koneksi internet.';
    }
    return msg;
  }
}
