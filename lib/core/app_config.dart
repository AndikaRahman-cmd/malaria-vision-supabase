/// Konfigurasi Supabase.
///
/// Isi nilai di bawah ini (atau kirim lewat --dart-define saat run):
///   flutter run --dart-define=SUPABASE_URL=https://xxxx.supabase.co \
///               --dart-define=SUPABASE_ANON_KEY=eyJ...
///
/// URL & anon key ada di Supabase Dashboard > Project Settings > API.
/// JANGAN pernah memasukkan service_role key ke aplikasi mobile.
class AppConfig {
  AppConfig._();

  /// MODE DATA DUMMY (default: aktif).
  /// Aplikasi berjalan penuh tanpa Supabase & tanpa backend: akun, riwayat,
  /// dan hasil analisis memakai data contoh di memori HP.
  /// Matikan saat backend/Supabase sudah siap:
  ///   flutter run --dart-define=USE_DUMMY=false
  static const bool useDummyData = bool.fromEnvironment(
    'USE_DUMMY',
    defaultValue: true,
  );

  /// Akun demo untuk mode dummy.
  static const String demoEmail = 'demo@malaria.app';
  static const String demoPassword = '123456';

  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://YOUR-PROJECT-REF.supabase.co',
  );

  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'YOUR-ANON-PUBLIC-KEY',
  );

  /// Nama bucket Storage untuk foto hasil scan.
  static const String storageBucket = 'scan-images';

  static bool get isSupabaseConfigured =>
      !supabaseUrl.contains('YOUR-PROJECT-REF') &&
      !supabaseAnonKey.contains('YOUR-ANON-PUBLIC-KEY');

  static const List<String> roles = [
    'Mahasiswa',
    'Analis Lab',
    'Tenaga Medis',
    'Peneliti',
  ];
}
