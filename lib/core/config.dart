import 'konstanta.dart';

/// Konfigurasi aplikasi & Supabase.
///
/// Kirim lewat --dart-define saat run:
///   flutter run --dart-define=SUPABASE_URL=https://xxxx.supabase.co \
///               --dart-define=SUPABASE_ANON_KEY=sb_publishable_...
class AppConfig {
  AppConfig._();

  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://jgcnrsnherneteflmrar.supabase.co',
  );

  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'sb_publishable_aQJ3LMzx2TG_jk8cmc0BvA_FeIcKMxc',
  );

  static const String storageBucket = 'scan-images';

  static bool get isSupabaseConfigured =>
      !supabaseUrl.contains('YOUR-PROJECT-REF') &&
      !supabaseAnonKey.contains('YOUR-ANON-PUBLIC-KEY');

  /// CytoMal ditujukan khusus untuk Peneliti (DESIGN.md Section 16).
  static const List<String> roles = AppConstants.allowedRoles;
}
