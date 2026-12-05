/// Data models representing the PCD (Digital Image Processing) pipeline,
/// handcrafted features, and classification results for Malaria microscopy.
library;

import '../services/api_service.dart';

enum SegmentationMethod {
  b0(
    code: 'b0',
    shortLabel: 'B0 Baseline',
    fullTitle: 'B0: Baseline (Whole Image)',
    description: 'Feature extraction from entire unsegmented image canvas',
    isProposed: false,
  ),
  b1(
    code: 'b1',
    shortLabel: 'B1 Otsu',
    fullTitle: 'B1: Otsu Thresholding',
    description:
        'Global bimodal intensity thresholding + morphological cleanup',
    isProposed: false,
  ),
  b2(
    code: 'b2',
    shortLabel: 'B2 Adaptive',
    fullTitle: 'B2: Adaptive Gaussian',
    description:
        'Local windowed thresholding adaptive to illumination gradients',
    isProposed: false,
  ),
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
  ),
  knn(code: 'knn', label: 'KNN (k=5)', subtitle: 'Non-parametric Baseline');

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

  /// true bila hasil berasal dari backend sungguhan (bukan data contoh/simulasi).
  final bool isReal;

  /// true bila backend memakai model terlatih (.joblib/.pkl).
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

    final xai = StringBuffer();
    if (hasDetailed) {
      xai
        ..write(
          'Pipeline P1 + SVM ($nFeatures fitur): kontras GLCM ${contrast.toStringAsFixed(2)}, '
          'simpangan baku L* ${stdL.toStringAsFixed(2)}, '
          'sirkularitas ${circularity.toStringAsFixed(3)}, '
          'rasio area ${(areaRatio * 100).toStringAsFixed(1)}%. ',
        )
        ..write(scoreText);
    } else {
      xai
        ..write(
          'Pipeline P1 + SVM ($nFeatures fitur): rasio area mask '
          '${(areaRatio * 100).toStringAsFixed(1)}%, '
          'sirkularitas ${circularity.toStringAsFixed(3)}. ',
        )
        ..write(scoreText);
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
      isReal: true,
      isProductionModel: production,
      rawResponse: json,
    );
  }
}

/// Repository providing fallback simulation data when the P1+SVM server is offline.
class MockAnalysisRepository {
  static const List<SpecimenSample> presetSamples = [
    SpecimenSample(
      id: 'SLD-MAL-4029',
      name: 'P. Falciparum (Ring Stage)',
      stage: 'Early Trophozoite Ring',
      actualClass: CellClass.parasitized,
      stainDescription: 'Giemsa pH 7.2 • 100x Oil Immersion',
    ),
    SpecimenSample(
      id: 'SLD-MAL-4030',
      name: 'P. Falciparum (Amoeboid)',
      stage: 'Mature Trophozoite Mass',
      actualClass: CellClass.parasitized,
      stainDescription: 'Giemsa pH 7.2 • 100x Oil Immersion',
    ),
    SpecimenSample(
      id: 'SLD-MAL-4028',
      name: 'Eritrosit Sehat (Biconcave)',
      stage: 'Normal Normocytic RBC',
      actualClass: CellClass.uninfected,
      stainDescription: 'Giemsa pH 7.2 • 100x Oil Immersion',
    ),
    SpecimenSample(
      id: 'SLD-MAL-4027',
      name: 'Howell-Jolly Body',
      stage: 'Nuclear Debris Remnant (Challenge)',
      actualClass: CellClass.uninfected,
      stainDescription: 'Giemsa pH 7.2 • 100x Oil Immersion',
    ),
  ];

  static SegmentationAnalysisResult evaluate({
    required SpecimenSample specimen,
    SegmentationMethod method = SegmentationMethod.p1,
    ClassifierType classifier = ClassifierType.svm,
  }) {
    final bool isParasitized = specimen.actualClass == CellClass.parasitized;

    const double fgBgRatio = 28.4;
    const int prepSegMs = 34;
    const int featMs = 14;
    const int classMs = 3;
    final double decisionScore = isParasitized ? 2.4180 : -2.8640;
    final double confidence = ApiService.confidenceFromDecisionScore(
      decisionScore,
    );

    final shape = ShapeFeatures(
      area: isParasitized ? 4650.0 : 4340.0,
      perimeter: isParasitized ? 258.2 : 242.0,
      circularity: isParasitized ? 0.876 : 0.931,
      areaRatio: isParasitized ? 0.284 : 0.265,
      solidity: isParasitized ? 0.942 : 0.974,
      aspectRatio: isParasitized ? 1.08 : 1.02,
    );

    final colorTexture = ColorTextureFeatures(
      meanL: isParasitized ? 54.2 : 62.1,
      stdL: isParasitized ? 16.4 : 7.9,
      meanA: isParasitized ? 18.2 : 14.1,
      meanB: isParasitized ? -8.4 : 2.3,
      glcmContrast: isParasitized ? 19.42 : 5.80,
      glcmHomogeneity: isParasitized ? 0.812 : 0.945,
      glcmEnergy: 0.452,
      lbpEnergy: 0.418,
    );

    final xaiExplanation =
        'Mode Simulasi P1 + SVM: klasterisasi warna CIE L*a*b* (k=3) + morfologi '
        'mengisolasi area sel dan mengekstraksi 46 fitur handcrafted. '
        'Hubungkan server API P1 + SVM untuk mendapatkan inferensi asli dari malaria_p1_svm.joblib.';

    return SegmentationAnalysisResult(
      specimen: specimen,
      method: method,
      classifier: classifier,
      predictedClass: isParasitized
          ? CellClass.parasitized
          : CellClass.uninfected,
      confidence: confidence,
      decisionScore: decisionScore,
      confidenceLevel: 'Tinggi',
      segFailed: false,
      hasDetailedFeatures: true,
      featureCount: 46,
      maskStatus: 'Optimal / Stabil (Klaster Lab P1)',
      fgBgRatio: fgBgRatio,
      shape: shape,
      colorTexture: colorTexture,
      latency: const LatencyMetrics(
        prepAndSegMs: prepSegMs,
        featureExtractionMs: featMs,
        classificationMs: classMs,
      ),
      xaiExplanation: xaiExplanation,
    );
  }
}
