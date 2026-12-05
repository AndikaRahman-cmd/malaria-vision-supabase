import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:malaria_vision_lab/models/segmentation_result.dart';
import 'package:malaria_vision_lab/services/api_service.dart';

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
  });
}
