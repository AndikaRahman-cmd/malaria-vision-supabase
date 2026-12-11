import 'constants/app_constants.dart';

/// Konfigurasi aplikasi & Supabase.
///
/// Kirim lewat --dart-define saat run untuk mode Supabase:
///   flutter run --dart-define=USE_DUMMY=false \
///               --dart-define=SUPABASE_URL=https://xxxx.supabase.co \
///               --dart-define=SUPABASE_ANON_KEY=eyJ...
class AppConfig {
  AppConfig._();

  /// MODE DATA DUMMY (default: aktif).
  static const bool useDummyData = bool.fromEnvironment(
    'USE_DUMMY',
    defaultValue: true,
  );

  /// Akun demo peneliti untuk mode dummy.
  static const String demoEmail = 'peneliti@cytomal.app';
  static const String demoPassword = '123456';

  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://YOUR-PROJECT-REF.supabase.co',
  );

  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'YOUR-ANON-PUBLIC-KEY',
  );

  static const String storageBucket = 'scan-images';

  static bool get isSupabaseConfigured =>
      !supabaseUrl.contains('YOUR-PROJECT-REF') &&
      !supabaseAnonKey.contains('YOUR-ANON-PUBLIC-KEY');

  /// CytoMal ditujukan khusus untuk Peneliti (DESIGN.md Section 16).
  static const List<String> roles = AppConstants.allowedRoles;
}
