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

  /// Akun demo untuk kedua peran resmi (DESIGN.md 1.2).
  static const String demoPublicEmail = 'umum@cytomal.app';
  static const String demoPublicPassword = '123456';

  static const String demoResearcherEmail = 'peneliti@cytomal.app';
  static const String demoResearcherPassword = '123456';

  /// Alias kompatibilitas dengan akun demo sebelumnya.
  static const String demoEmail = demoResearcherEmail;
  static const String demoPassword = demoResearcherPassword;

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

  /// Hanya dua peran pengguna sesuai DESIGN.md 1.2 (tidak ada Admin).
  static const List<String> roles = AppConstants.allowedRoles;
}
