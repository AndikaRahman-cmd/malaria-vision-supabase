import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:malaria_vision_lab/models/riwayat_scan.dart';
import 'package:malaria_vision_lab/models/hasil_analisis.dart';
import 'package:malaria_vision_lab/services/api.dart';
import 'package:malaria_vision_lab/services/cek_gambar.dart';
import 'package:malaria_vision_lab/services/ekspor_csv.dart';

void main() {
  group('ApiService & P1+SVM response parsing', () {
    test('decodeBase64Image mendukung data URI maupun raw base64', () {
      final rawBytes = Uint8List.fromList([137, 80, 78, 71, 13, 10, 26, 10]);
      final b64 = base64Encode(rawBytes);

      expect(ApiService.decodeBase64Image(b64), equals(rawBytes));
      expect(
        ApiService.decodeBase64Image('data:image/png;base64,$b64'),
        equals(rawBytes),
      );
      expect(ApiService.decodeBase64Image(''), isNull);
      expect(ApiService.decodeBase64Image(null), isNull);
    });

    test('normalisasi respons asli malaria-api (tanpa field features)', () {
      final raw = <String, dynamic>{
        'filename': 'cell_01.png',
        'pipeline': 'P1 + SVM',
        'prediction': 'Parasitized',
        'label_id': 1,
        'status_id': 'TERINFEKSI',
        'decision_score': 2.15,
        'confidence_level': 'Tinggi',
        'mask_qc': {
          'seg_failed': false,
          'shape_area_ratio': 0.3421,
          'shape_circularity': 0.8742,
        },
        'inference_ms': 46.5,
        'visuals': {
          'mask_p1_png': 'data:image/png;base64,iVBORw0KGgo=',
          'contour_overlay_png': 'data:image/png;base64,iVBORw0KGgo=',
        },
      };

      final res = SegmentationAnalysisResult.fromBackend(raw);

      expect(res.predictedClass, CellClass.parasitized);
      expect(res.method, SegmentationMethod.p1);
      expect(res.classifier, ClassifierType.svm);
      expect(res.isReal, isTrue);
      expect(res.isProductionModel, isTrue);
      expect(res.hasDetailedFeatures, isFalse);
      expect(res.decisionScore, closeTo(2.15, 0.0001));
      expect(res.confidenceLevel, 'Tinggi');
      expect(res.confidence, greaterThan(85.0));
      expect(res.confidence, lessThanOrEqualTo(99.9));
      expect(res.shape.areaRatio, closeTo(0.3421, 0.0001));
      expect(res.shape.circularity, closeTo(0.8742, 0.0001));
      expect(res.latency.totalMs, 47);
      expect(res.rawResponse?['confidence'], closeTo(res.confidence, 0.01));
      expect(res.rawResponse?['is_production_model'], isTrue);
    });

    test('normalisasi respons backend/app.py dengan 46 fitur lengkap', () {
      final raw = <String, dynamic>{
        'filename': 'cell_02.png',
        'pipeline': 'P1 + SVM',
        'prediction': 'Uninfected',
        'label_id': 0,
        'status_id': 'SEHAT',
        'decision_score': -1.92,
        'confidence_level': 'Tinggi',
        'confidence': 87.21,
        'is_production_model': true,
        'mask_status': 'Optimal / Stabil (K-Means P1)',
        'n_features': 46,
        'mask_qc': {
          'seg_failed': false,
          'shape_area_ratio': 0.41,
          'shape_circularity': 0.912,
        },
        'features': {
          'shape': {
            'area': 6717.0,
            'perimeter': 304.2,
            'circularity': 0.912,
            'area_ratio': 0.41,
            'solidity': 0.968,
            'aspect_ratio': 1.03,
          },
          'color': {
            'mean_l': 62.5,
            'std_l': 8.3,
            'mean_a': 13.4,
            'mean_b_ch': 1.8,
          },
          'texture': {
            'glcm_contrast': 6.45,
            'glcm_homogeneity': 0.91,
            'glcm_energy': 0.42,
            'lbp_energy': 0.39,
          },
        },
        'timing': {
          'preprocessing_ms': 25.0,
          'feature_extraction_ms': 14.0,
          'inference_ms': 2.0,
          'total_ms': 41.0,
        },
      };

      final res = SegmentationAnalysisResult.fromBackend(raw);

      expect(res.predictedClass, CellClass.uninfected);
      expect(res.hasDetailedFeatures, isTrue);
      expect(res.isProductionModel, isTrue);
      expect(res.confidence, closeTo(87.21, 0.01));
      expect(res.shape.area, closeTo(6717.0, 0.1));
      expect(res.shape.solidity, closeTo(0.968, 0.001));
      expect(res.colorTexture.glcmContrast, closeTo(6.45, 0.01));
      expect(res.latency.totalMs, 41);
    });

    test('ApiServerException mengenali error penolakan citra non-malaria', () {
      const err422 = ApiServerException(
        'Citra tidak dikenali sebagai sel darah merah.',
        statusCode: 422,
        code: 'INVALID_MALARIA_IMAGE',
      );
      const err500 = ApiServerException('Internal error', statusCode: 500);

      expect(err422.isInvalidMalariaImage, isTrue);
      expect(err500.isInvalidMalariaImage, isFalse);
    });

    test('parsing xai_top_features (Linear SVM w * z) tersimpan dengan benar', () {
      final raw = <String, dynamic>{
        'prediction': 'Parasitized',
        'decision_score': 1.45,
        'confidence_level': 'Sedang',
        'mask_qc': {'seg_failed': false, 'shape_area_ratio': 0.55},
        'xai_top_features': [
          {
            'feature': 'glcm_dissimilarity_d2',
            'raw_value': 4.12,
            'z_score': 1.35,
            'svm_weight': 12.679,
            'contribution': 17.1166,
            'direction': 'Parasitized',
          },
          {
            'feature': 'color_L_mean',
            'raw_value': 68.4,
            'z_score': 0.52,
            'svm_weight': -4.8936,
            'contribution': -2.5447,
            'direction': 'Uninfected',
          },
        ],
      };

      final res = SegmentationAnalysisResult.fromBackend(raw);
      expect(res.xaiTopFeatures, hasLength(2));
      expect(res.xaiTopFeatures.first.feature, 'glcm_dissimilarity_d2');
      expect(res.xaiTopFeatures.first.pushesParasitized, isTrue);
      expect(res.xaiTopFeatures.last.pushesParasitized, isFalse);
      expect(res.xaiExplanation, contains('glcm_dissimilarity_d2'));
    });

    test('EvaluationMetrics menghitung TP/FP/FN/TN, Akurasi, Precision, Recall, F1', () {
      ScanRecord make(String id, String pred, String? gt) => ScanRecord(
        id: id,
        userId: 'u1',
        method: 'p1',
        classifier: 'svm',
        prediction: pred,
        confidence: 90,
        timing: gt == null ? const {} : {'ground_truth': gt},
        createdAt: DateTime(2026, 12, 14),
      );

      final metrics = EvaluationMetrics.fromRecords([
        make('1', 'Parasitized', 'Parasitized'), // TP
        make('2', 'Parasitized', 'Parasitized'), // TP
        make('3', 'Parasitized', 'Uninfected'), // FP
        make('4', 'Uninfected', 'Parasitized'), // FN
        make('5', 'Uninfected', 'Uninfected'), // TN
        make('6', 'Uninfected', 'Uninfected'), // TN
        make('7', 'Parasitized', null), // diabaikan (belum diverifikasi)
      ]);

      expect(metrics.totalVerified, 6);
      expect(metrics.tp, 2);
      expect(metrics.fp, 1);
      expect(metrics.fn, 1);
      expect(metrics.tn, 2);
      expect(metrics.accuracy, closeTo(66.67, 0.05));
      expect(metrics.precision, closeTo(66.67, 0.05));
      expect(metrics.recall, closeTo(66.67, 0.05));
      expect(metrics.f1Score, closeTo(66.67, 0.05));
    });

    test('buildScansCsv menyertakan fitur + ground truth & menghormati anonimisasi', () {
      final records = [
        ScanRecord(
          id: 'rec-secret-1',
          userId: 'u1',
          sampleCode: 'SLD-001',
          notes: 'Catatan sensitif peneliti',
          method: 'p1',
          classifier: 'svm',
          prediction: 'Parasitized',
          confidence: 91.5,
          isProductionModel: true,
          features: {
            'shape': {'area_ratio': 0.52},
            'color': {'mean_l': 60.1},
          },
          timing: {
            'total_ms': 42,
            'decision_score': 2.3456,
            'confidence_level': 'Tinggi',
            'ground_truth': 'Parasitized',
          },
          createdAt: DateTime.utc(2026, 12, 14, 10, 0),
        ),
      ];

      final normalCsv = buildScansCsv(records, anonymize: false);
      expect(normalCsv, contains('rec-secret-1'));
      expect(normalCsv, contains('SLD-001'));
      expect(normalCsv, contains('Catatan sensitif peneliti'));
      expect(normalCsv, contains('2.3456'));
      expect(normalCsv, contains('shape.area_ratio'));
      expect(normalCsv, contains('color.mean_l'));

      final anonCsv = buildScansCsv(records, anonymize: true);
      expect(anonCsv, isNot(contains('rec-secret-1')));
      expect(anonCsv, isNot(contains('SLD-001')));
      expect(anonCsv, isNot(contains('Catatan sensitif peneliti')));
      expect(anonCsv, contains('ANON-1'));
      expect(anonCsv, contains('2.3456'));
      expect(anonCsv, contains('Parasitized'));
    });

    test(
      'ImageQualityService.inspect mengizinkan sel NIH kecil 50x50 namun menolak <32px',
      () async {
        TestWidgetsFlutterBinding.ensureInitialized();

        Future<Uint8List> encodeSolidPng(int width, int height) async {
          final recorder = ui.PictureRecorder();
          final canvas = Canvas(recorder);
          final paint = Paint()..color = const Color(0xFFD0A0C0);
          // Buat variasi warna sederhana agar ukuran PNG > 512 byte untuk 50x50.
          for (var y = 0; y < height; y += 2) {
            paint.color = Color.fromARGB(
              255,
              150 + (y * 3) % 90,
              120 + (y * 5) % 90,
              170 + (y * 7) % 80,
            );
            canvas.drawRect(
              Rect.fromLTWH(0, y.toDouble(), width.toDouble(), 2),
              paint,
            );
          }
          final pic = recorder.endRecording();
          final img = await pic.toImage(width, height);
          final bd = await img.toByteData(format: ui.ImageByteFormat.png);
          img.dispose();
          pic.dispose();
          return bd!.buffer.asUint8List();
        }

        final png50 = await encodeSolidPng(50, 50);
        // Pastikan ukuran >= 512 byte bila kompresi PNG sangat rapat.
        final padded50 = png50.length >= 512
            ? png50
            : Uint8List.fromList([
                ...png50,
                ...List<int>.filled(512 - png50.length, 0),
              ]);
        final okReport = await ImageQualityService.inspect(padded50);
        expect(okReport.width, 50);
        expect(okReport.height, 50);
        expect(okReport.isResolutionAdequate, isTrue);
        expect(okReport.isReady, isTrue);

        final png24 = await encodeSolidPng(24, 24);
        final tooSmall = await ImageQualityService.inspect(png24);
        expect(tooSmall.width, 24);
        expect(tooSmall.height, 24);
        expect(tooSmall.isResolutionAdequate, isFalse);
        expect(tooSmall.isReady, isFalse);
      },
    );

    test('ReportExportService menyusun nama file CSV aman & stempel waktu', () {
      expect(
        ReportExportService.sanitizeFileName('SMP: 12/34 *uji?'),
        'SMP_12_34_uji',
      );
      expect(
        ReportExportService.sanitizeFileName('   '),
        'laporan',
      );
      expect(
        ReportExportService.fileTimestamp(DateTime(2026, 12, 14, 9, 5)),
        '20261214_0905',
      );
    });
  });
}
