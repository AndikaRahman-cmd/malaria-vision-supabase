/// Konstanta identitas merek, aset, dan teks medis resmi CytoMal.
class AppConstants {
  AppConstants._();

  static const String appName = 'CytoMal';
  static const String appTagline = 'Intelligent Malaria Detection';
  static const String appVersion = '1.0.0';

  // Assets
  static const String appIconAsset = 'assets/images/cytomal_icon.jpg';
  static const String appLogoAsset = 'assets/images/cytomal_logo.jpg';

  // User Roles (DESIGN.md 1.2 — hanya dua peran, tanpa Admin)
  static const String rolePublic = 'Masyarakat Umum';
  static const String roleResearcher = 'Peneliti';
  static const List<String> allowedRoles = [rolePublic, roleResearcher];

  // Medical Disclaimer (DESIGN.md 9.7 & 14)
  static const String aiDisclaimerShort =
      'Hasil AI bukan diagnosis medis. Konfirmasikan selalu dengan dokter atau tenaga kesehatan.';

  static const String aiDisclaimerFull =
      'Hasil prediksi AI merupakan alat bantu skrining awal berdasarkan citra mikroskopis dan bukan diagnosis medis resmi. '
      'Skor keyakinan (confidence score) menunjukkan tingkat keyakinan model terhadap klasifikasi citra, bukan probabilitas seseorang terinfeksi malaria. '
      'Hasil tidak terdeteksi tidak dapat memastikan seseorang bebas dari malaria. '
      'Selalu lakukan pemeriksaan konfirmasi bersama dokter atau laboratorium klinis.';

  static const String dataPrivacyNotice =
      'Citra mikroskopis dan riwayat deteksi Anda disimpan secara privat dan hanya dapat diakses oleh akun Anda sendiri. '
      'Pada mode Supabase, data dilindungi oleh Row Level Security (RLS) dan penyimpanan privat. '
      'Anda dapat menghapus riwayat deteksi maupun catatan penelitian kapan saja melalui menu Riwayat atau Dokumentasi Penelitian.';
}
