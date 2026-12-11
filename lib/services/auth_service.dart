import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/app_config.dart';
import '../core/constants/app_constants.dart';
import '../models/scan_record.dart';
import 'dummy_store.dart';

/// Autentikasi & profil peneliti. Otomatis memakai DummyStore bila mode dummy aktif,
/// atau Supabase bila `--dart-define=USE_DUMMY=false`.
class AuthService {
  AuthService._();

  static bool get _dummy => AppConfig.useDummyData;
  static SupabaseClient get _db => Supabase.instance.client;

  static final ValueNotifier<int> profileRevision = ValueNotifier<int>(0);
  static void _bumpProfile() => profileRevision.value++;

  static String? get currentEmail =>
      _dummy ? DummyStore.currentEmail : _db.auth.currentUser?.email;

  static Session? get currentSession => _db.auth.currentSession;
  static Stream<AuthState> get authChanges => _db.auth.onAuthStateChange;

  static Future<void> signIn({
    required String email,
    required String password,
  }) async {
    if (_dummy) {
      await Future<void>.delayed(const Duration(milliseconds: 450));
      DummyStore.signIn(email, password);
      _bumpProfile();
      return;
    }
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

  /// true bila sesi langsung aktif, false bila perlu konfirmasi email.
  static Future<bool> signUp({
    required String fullName,
    required String email,
    required String password,
    String role = AppConstants.roleResearcher,
  }) async {
    if (_dummy) {
      await Future<void>.delayed(const Duration(milliseconds: 500));
      DummyStore.signUp(fullName, email, password, AppConstants.roleResearcher);
      _bumpProfile();
      return true;
    }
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
    if (_dummy) {
      DummyStore.signOut();
      _bumpProfile();
      return;
    }
    await _db.auth.signOut();
    _bumpProfile();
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
        role: AppConstants.roleResearcher,
      );
    }
    return UserProfile.fromMap(row);
  }

  static Future<void> updateProfile({
    required String fullName,
    String role = AppConstants.roleResearcher,
  }) async {
    if (_dummy) {
      DummyStore.updateProfile(fullName, AppConstants.roleResearcher);
      _bumpProfile();
      return;
    }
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
