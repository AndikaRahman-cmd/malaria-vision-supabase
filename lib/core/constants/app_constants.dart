/// Konstanta identitas merek, aset, dan teks ilmiah resmi CytoMal (DESIGN.md).
class AppConstants {
  AppConstants._();

  static const String appName = 'CytoMal';
  static const String appTagline = 'Intelligent Malaria Detection';
  static const String appVersion = '1.0.0';

  // Assets
  static const String appIconAsset = 'assets/images/cytomal_icon.jpg';
  static const String appLogoAsset = 'assets/images/cytomal_logo.jpg';

  // Peran tunggal sesuai DESIGN.md Section 1 & 16: Peneliti
  static const String roleResearcher = 'Peneliti';
  static const List<String> allowedRoles = [roleResearcher];

  // Responsible AI Disclaimer (DESIGN.md 9.7 & 14)
  static const String aiDisclaimerShort =
      'Hasil AI ditujukan untuk mendukung penelitian dan analisis citra, bukan sebagai diagnosis medis definitif.';

  static const String aiDisclaimerFull =
      'Hasil prediksi AI ditujukan untuk mendukung penelitian dan analisis citra mikroskopis. '
      'Skor keyakinan (confidence score) menunjukkan tingkat keyakinan model terhadap klasifikasi citra, bukan probabilitas infeksi. '
      'Hasil ini tidak boleh diperlakukan sebagai diagnosis medis definitif.';

  static const String dataPrivacyNotice =
      'Citra mikroskopis, riwayat deteksi, dan catatan penelitian disimpan secara privat dan hanya dapat diakses oleh akun peneliti Anda. '
      'Pada mode Supabase, data dilindungi oleh Row Level Security (RLS) dan bucket penyimpanan privat. '
      'Penghapusan data mengikuti kebijakan retensi dan memerlukan konfirmasi eksplisit.';
}
