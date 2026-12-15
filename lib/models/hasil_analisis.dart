/// Data models representing the PCD (Digital Image Processing) pipeline,
/// handcrafted features, Linear SVM XAI contributions, and classification results.
library;

import '../services/api.dart';

enum SegmentationMethod {
  p1(
    code: 'p1',
    shortLabel: 'P1 K-Means',
    fullTitle: 'P1: K-Means CIE L*a*b* + Morfologi',
    description:
        'Segmentasi P1 (K-Means k=3 CIE L*a*b* + Morfologi) dengan 46 fitur handcrafted',
    isProposed: true,
  );

  final String code;
  final String shortLabel;
  final String fullTitle;
  final String description;
  final bool isProposed;

  const SegmentationMethod({
    required this.code,
    required this.shortLabel,
    required this.fullTitle,
    required this.description,
    required this.isProposed,
  });
}

enum ClassifierType {
  svm(
    code: 'svm',
    label: 'SVM (Linear, C=10)',
    subtitle: 'Model Terbaik • 46 Fitur Handcrafted',
  );

  final String code;
  final String label;
  final String subtitle;
  const ClassifierType({
    required this.code,
    required this.label,
    required this.subtitle,
  });
}

enum CellClass {
  parasitized(label: 'PARASITIZED', code: '+1', isInfected: true),
  uninfected(label: 'UNINFECTED', code: '0', isInfected: false);

  final String label;
  final String code;
  final bool isInfected;
  const CellClass({
    required this.label,
    required this.code,
    required this.isInfected,
  });
}

class ShapeFeatures {
  final double area; // in px²
  final double perimeter; // in px
  final double circularity; // 4π*Area/P², 0.00 to 1.00
  final double areaRatio; // Object-to-image area ratio
  final double? solidity;
  final double? aspectRatio;

  const ShapeFeatures({
    required this.area,
    required this.perimeter,
    required this.circularity,
    required this.areaRatio,
    this.solidity,
    this.aspectRatio,
  });
}

class ColorTextureFeatures {
  final double meanL; // CIE L* Lightness (0-100)
  final double stdL; // Stroma standard deviation
  final double meanA; // Giemsa chromatin magenta chroma (+a*)
  final double meanB; // Blue-yellow chroma
  final double glcmContrast; // Texture co-occurrence contrast
  final double glcmHomogeneity; // GLCM inverse difference moment (0.00-1.00)
  final double glcmEnergy; // Uniformity / ASM
  final double lbpEnergy; // Local Binary Pattern energy

  const ColorTextureFeatures({
    required this.meanL,
    required this.stdL,
    required this.meanA,
    required this.meanB,
    required this.glcmContrast,
    required this.glcmHomogeneity,
    required this.glcmEnergy,
    required this.lbpEnergy,
  });
}

class LatencyMetrics {
  final int prepAndSegMs;
  final int featureExtractionMs;
  final int classificationMs;
  final double? totalOverrideMs;

  const LatencyMetrics({
    required this.prepAndSegMs,
    required this.featureExtractionMs,
    required this.classificationMs,
    this.totalOverrideMs,
  });

  int get totalMs =>
      totalOverrideMs != null
          ? totalOverrideMs!.round()
          : prepAndSegMs + featureExtractionMs + classificationMs;
}

/// Kontribusi matematis eksak satu fitur pada Linear SVM (`w_i * z_i`).
class SvmFeatureContribution {
  final String feature;
  final double rawValue;
  final double zScore;
  final double svmWeight;
  final double contribution;
  final String direction; // 'Parasitized' | 'Uninfected'

  const SvmFeatureContribution({
    required this.feature,
    required this.rawValue,
    required this.zScore,
    required this.svmWeight,
    required this.contribution,
    required this.direction,
  });

  bool get pushesParasitized => direction.toLowerCase() == 'parasitized';

  factory SvmFeatureContribution.fromMap(Map<String, dynamic> m) {
    double d(dynamic v) => v is num ? v.toDouble() : 0.0;
    final contrib = d(m['contribution']);
    return SvmFeatureContribution(
      feature: (m['feature'] ?? '').toString(),
      rawValue: d(m['raw_value']),
      zScore: d(m['z_score']),
      svmWeight: d(m['svm_weight']),
      contribution: contrib,
      direction:
          (m['direction'] ?? (contrib >= 0 ? 'Parasitized' : 'Uninfected'))
              .toString(),
    );
  }

  Map<String, dynamic> toMap() => {
    'feature': feature,
    'raw_value': rawValue,
    'z_score': zScore,
    'svm_weight': svmWeight,
    'contribution': contribution,
    'direction': direction,
  };
}

class SpecimenSample {
  final String id;
  final String name;
  final String stage;
  final CellClass actualClass;
  final String stainDescription;

  const SpecimenSample({
    required this.id,
    required this.name,
    required this.stage,
    required this.actualClass,
    required this.stainDescription,
  });
}

class SegmentationAnalysisResult {
  final SpecimenSample specimen;
  final SegmentationMethod method;
  final ClassifierType classifier;
  final CellClass predictedClass;
  final double confidence; // 0-100
  final double? decisionScore; // SVM decision_function signed margin
  final String? confidenceLevel; // Tinggi / Sedang / Rendah
  final bool segFailed; // true bila segmentasi P1 fallback ke seluruh citra
  final bool hasDetailedFeatures;
  final int featureCount;
  final String maskStatus;
  final double fgBgRatio; // percentage e.g. 28.4%
  final ShapeFeatures shape;
  final ColorTextureFeatures colorTexture;
  final LatencyMetrics latency;
  final String xaiExplanation;
  final List<SvmFeatureContribution> xaiTopFeatures;

  /// true bila hasil berasal dari backend sungguhan.
  final bool isReal;

  /// true bila backend memakai model terlatih (`malaria_p1_svm.joblib`).
  final bool isProductionModel;

  /// Respons JSON ternormalisasi backend (dipakai saat menyimpan ke riwayat/Supabase).
  final Map<String, dynamic>? rawResponse;

  const SegmentationAnalysisResult({
    required this.specimen,
    required this.method,
    required this.classifier,
    required this.predictedClass,
    required this.confidence,
    required this.maskStatus,
    required this.fgBgRatio,
    required this.shape,
    required this.colorTexture,
    required this.latency,
    required this.xaiExplanation,
    this.xaiTopFeatures = const [],
    this.decisionScore,
    this.confidenceLevel,
    this.segFailed = false,
    this.hasDetailedFeatures = true,
    this.featureCount = 46,
    this.isReal = false,
    this.isProductionModel = false,
    this.rawResponse,
  });

  /// Bangun hasil dari respons JSON backend FastAPI (`POST /predict`).
  factory SegmentationAnalysisResult.fromBackend(
    Map<String, dynamic> rawJson, {
    SegmentationMethod method = SegmentationMethod.p1,
    ClassifierType classifier = ClassifierType.svm,
  }) {
    final json = ApiService.normalizePredictResponse(rawJson);

    double d(dynamic v) => v is num ? v.toDouble() : 0.0;
    double? dOpt(dynamic v) => v is num ? v.toDouble() : null;
    Map<String, dynamic> m(dynamic v) =>
        Map<String, dynamic>.from((v as Map?) ?? const {});

    final features = m(json['features']);
    final shape = m(features['shape']);
    final color = m(features['color']);
    final texture = m(features['texture']);
    final maskQc = m(json['mask_qc']);
    final timing = m(json['timing']);

    final rawXai = json['xai_top_features'];
    final xaiTop = rawXai is List
        ? rawXai
              .whereType<Map>()
              .map(
                (item) => SvmFeatureContribution.fromMap(
                  Map<String, dynamic>.from(item),
                ),
              )
              .toList()
        : const <SvmFeatureContribution>[];

    final predicted =
        (json['prediction'] ?? '').toString().toLowerCase() == 'parasitized'
        ? CellClass.parasitized
        : CellClass.uninfected;
    final production = json['is_production_model'] == true;
    final decisionScore = dOpt(json['decision_score']);
    final confidenceLevel = json['confidence_level']?.toString();
    final segFailed = maskQc['seg_failed'] == true;
    final hasDetailed = json['has_detailed_features'] == true;
    final nFeatures = (json['n_features'] as num?)?.toInt() ?? 46;

    final areaRatio = dOpt(shape['area_ratio']) ?? d(maskQc['shape_area_ratio']);
    final circularity =
        dOpt(shape['circularity']) ?? d(maskQc['shape_circularity']);
    final contrast = d(texture['glcm_contrast']);
    final stdL = d(color['std_l']);

    final scoreText = decisionScore != null
        ? 'Skor margin SVM ${decisionScore >= 0 ? '+' : ''}${decisionScore.toStringAsFixed(4)}'
          '${confidenceLevel != null ? ' ($confidenceLevel)' : ''}. '
        : '';

    final topText = xaiTop.isNotEmpty
        ? 'Fitur paling dominan: ${xaiTop.take(2).map((e) => '${e.feature} (${e.contribution >= 0 ? '+' : ''}${e.contribution.toStringAsFixed(2)})').join(', ')}. '
        : '';

    final xai = StringBuffer();
    if (hasDetailed) {
      xai
        ..write(
          'Pipeline P1 + SVM ($nFeatures fitur): kontras GLCM ${contrast.toStringAsFixed(2)}, '
          'simpangan baku L* ${stdL.toStringAsFixed(2)}, '
          'sirkularitas ${circularity.toStringAsFixed(3)}, '
          'rasio area ${(areaRatio * 100).toStringAsFixed(1)}%. ',
        )
        ..write(scoreText)
        ..write(topText);
    } else {
      xai
        ..write(
          'Pipeline P1 + SVM ($nFeatures fitur): rasio area mask '
          '${(areaRatio * 100).toStringAsFixed(1)}%, '
          'sirkularitas ${circularity.toStringAsFixed(3)}. ',
        )
        ..write(scoreText)
        ..write(topText);
    }
    if (segFailed) {
      xai.write(
        'Catatan: segmentasi P1 memakai fallback seluruh citra karena area mask di bawah ambang minimum.',
      );
    } else {
      xai.write(
        production
            ? 'Prediksi dihasilkan langsung oleh model terlatih malaria_p1_svm.joblib.'
            : 'Prediksi memakai mode heuristik.',
      );
    }

    final totalOverride =
        dOpt(timing['total_ms']) ?? dOpt(json['inference_ms']);

    return SegmentationAnalysisResult(
      specimen: SpecimenSample(
        id: 'UPLOAD-${DateTime.now().millisecondsSinceEpoch}',
        name: 'Citra Unggahan (${predicted.label})',
        stage: 'Hasil analisis P1 + SVM',
        actualClass: predicted,
        stainDescription: 'Citra unggahan pengguna',
      ),
      method: method,
      classifier: classifier,
      predictedClass: predicted,
      confidence: d(json['confidence']),
      decisionScore: decisionScore,
      confidenceLevel: confidenceLevel,
      segFailed: segFailed,
      hasDetailedFeatures: hasDetailed,
      featureCount: nFeatures,
      maskStatus: (json['mask_status'] ?? 'Optimal / Stabil (K-Means P1)')
          .toString(),
      fgBgRatio: areaRatio * 100,
      shape: ShapeFeatures(
        area: d(shape['area']),
        perimeter: d(shape['perimeter']),
        circularity: circularity,
        areaRatio: areaRatio,
        solidity: dOpt(shape['solidity']),
        aspectRatio: dOpt(shape['aspect_ratio']),
      ),
      colorTexture: ColorTextureFeatures(
        meanL: d(color['mean_l']),
        stdL: stdL,
        meanA: d(color['mean_a']),
        meanB: d(color['mean_b_ch']),
        glcmContrast: contrast,
        glcmHomogeneity: d(texture['glcm_homogeneity']),
        glcmEnergy: d(texture['glcm_energy']),
        lbpEnergy: d(texture['lbp_energy']),
      ),
      latency: LatencyMetrics(
        prepAndSegMs: d(timing['preprocessing_ms']).round(),
        featureExtractionMs: d(timing['feature_extraction_ms']).round(),
        classificationMs: d(timing['inference_ms']).round(),
        totalOverrideMs: totalOverride,
      ),
      xaiExplanation: xai.toString(),
      xaiTopFeatures: xaiTop,
      isReal: true,
      isProductionModel: production,
      rawResponse: json,
    );
  }
}
