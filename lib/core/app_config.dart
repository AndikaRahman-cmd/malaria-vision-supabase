import 'constants/app_constants.dart';

/// Konfigurasi aplikasi & Supabase.
///
/// Kirim lewat --dart-define saat run:
///   flutter run --dart-define=SUPABASE_URL=https://xxxx.supabase.co \
///               --dart-define=SUPABASE_ANON_KEY=sb_publishable_...
class AppConfig {
  AppConfig._();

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
