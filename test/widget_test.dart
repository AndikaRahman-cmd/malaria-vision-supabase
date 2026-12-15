import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:malaria_vision_lab/core/tema/tema.dart';
import 'package:malaria_vision_lab/models/riwayat_scan.dart';
import 'package:malaria_vision_lab/models/hasil_analisis.dart';
import 'package:malaria_vision_lab/screens/auth/login.dart';
import 'package:malaria_vision_lab/screens/auth/register.dart';
import 'package:malaria_vision_lab/screens/hasil_deteksi.dart';
import 'package:malaria_vision_lab/screens/deteksi.dart';
import 'package:malaria_vision_lab/screens/detail_riwayat.dart';
import 'package:malaria_vision_lab/screens/setup_supabase.dart';
import 'package:malaria_vision_lab/widgets/navigasi_bawah.dart';

void main() {
  testWidgets('Layar setup tampil bila Supabase belum dikonfigurasi', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.lightTheme, home: const SetupRequiredScreen()),
    );
    expect(find.text('Supabase belum dikonfigurasi'), findsOneWidget);
  });

  testWidgets('LoginScreen khusus peneliti tanpa peran Masyarakat Umum', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.lightTheme, home: const LoginScreen()),
    );
    expect(find.text('Masuk'), findsWidgets);
    expect(find.text('Alamat Email'), findsOneWidget);
    expect(find.text('Kata Sandi'), findsOneWidget);
    expect(find.text('Masyarakat'), findsNothing);
  });

  testWidgets('RegisterScreen khusus peneliti (tanpa Masyarakat Umum & Admin)', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.lightTheme, home: const RegisterScreen()),
    );
    expect(find.text('Daftar Akun Peneliti'), findsOneWidget);
    expect(find.text('Masyarakat Umum'), findsNothing);
    expect(find.text('Admin'), findsNothing);
  });

  testWidgets('DetectionScreen tidak lagi menampilkan Sampel Referensi', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.lightTheme, home: const DetectionScreen()),
    );
    await tester.pump();

    expect(find.text('Unggah dari Galeri'), findsOneWidget);
    expect(find.text('Ambil dari Kamera'), findsOneWidget);
    expect(find.text('Sampel Referensi (Simulasi)'), findsNothing);
  });

  testWidgets(
    'DetectionResultScreen dan ScanDetailScreen tidak menampilkan tombol Buat/Ubah Catatan Penelitian',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final result = SegmentationAnalysisResult.fromBackend({
        'prediction': 'Uninfected',
        'decision_score': -2.1,
        'confidence_level': 'Tinggi',
        'mask_qc': {
          'seg_failed': false,
          'shape_area_ratio': 0.71,
          'shape_circularity': 0.85,
        },
        'xai_top_features': [
          {
            'feature': 'glcm_dissimilarity_d2',
            'raw_value': 1.2,
            'z_score': -0.9,
            'svm_weight': 12.67,
            'contribution': -11.4,
            'direction': 'Uninfected',
          },
        ],
        'inference_ms': 42.0,
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: DetectionResultScreen(
            analysis: result,
            isSimulation: false,
            analyzedAt: DateTime(2026, 12, 14),
            heroTag: 'detection-cell-preview',
          ),
        ),
      );
      expect(find.text('Buat / Ubah Catatan Penelitian'), findsNothing);
      expect(find.text('Simpan Rekaman'), findsOneWidget);
      expect(find.textContaining('Margin Linear SVM'), findsOneWidget);
      expect(
        find.text('Label Aktual / Ground Truth (Opsional)'),
        findsOneWidget,
      );
      expect(find.text('glcm_dissimilarity_d2'), findsOneWidget);
      expect(find.byType(Hero), findsOneWidget);

      final record = ScanRecord(
        id: 'scan-1',
        userId: 'user-1',
        method: 'p1',
        classifier: 'svm',
        prediction: 'Uninfected',
        confidence: 90.0,
        isProductionModel: true,
        timing: {
          'decision_score': -2.1,
          'confidence_level': 'Tinggi',
          'ground_truth': 'Uninfected',
          'xai_top_features': [
            {
              'feature': 'color_L_mean',
              'raw_value': 62.0,
              'z_score': 0.4,
              'svm_weight': -4.89,
              'contribution': -1.95,
              'direction': 'Uninfected',
            },
          ],
        },
        createdAt: DateTime(2026, 12, 14),
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: ScanDetailScreen(
            record: record,
            heroTag: 'history-scan-scan-1',
          ),
        ),
      );
      expect(find.text('Buat Catatan Riset dari Rekaman Ini'), findsNothing);
      expect(find.text('Label Aktual (Ground Truth)'), findsOneWidget);
      expect(find.text('✓ Sesuai Prediksi'), findsOneWidget);
      expect(find.text('color_L_mean'), findsOneWidget);
      expect(find.byType(Hero), findsOneWidget);

      // Tap tombol Ekspor di AppBar untuk memastikan hanya ekspor CSV yang tersedia
      await tester.tap(find.byTooltip('Ekspor laporan (CSV)'));
      await tester.pumpAndSettle();
      expect(find.text('Ekspor Laporan CSV'), findsOneWidget);
      expect(find.text('Simpan File CSV (.csv)'), findsOneWidget);
      expect(find.textContaining('.txt'), findsNothing);
      expect(find.textContaining('.json'), findsNothing);
      expect(find.textContaining('Papan Klip'), findsNothing);
    },
  );

  testWidgets('AppBottomNavBar memakai label bahasa Indonesia yang seragam', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          bottomNavigationBar: AppBottomNavBar(currentIndex: 0, onTap: (_) {}),
        ),
      ),
    );
    expect(find.text('Beranda'), findsOneWidget);
    expect(find.text('Deteksi'), findsOneWidget);
    expect(find.text('Riwayat'), findsOneWidget);
    expect(find.text('Home'), findsNothing);
    expect(find.text('History'), findsNothing);
  });
}
