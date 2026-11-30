import 'package:flutter/foundation.dart';

import '../core/app_config.dart';
import '../core/constants/app_constants.dart';
import '../models/patient.dart';
import '../models/research_note.dart';
import '../models/scan_record.dart';
import '../models/segmentation_result.dart';

class _DummyUser {
  String email;
  String password;
  String fullName;
  String role;
  _DummyUser(this.email, this.password, this.fullName, this.role);
}

/// Penyimpanan data contoh di memori untuk MODE DUMMY.
/// Mendukung dua peran resmi: Masyarakat Umum & Peneliti.
class DummyStore {
  DummyStore._();

  static final ValueNotifier<bool> loggedIn = ValueNotifier<bool>(false);
  static final ValueNotifier<int> profileRevision = ValueNotifier<int>(0);
  static String? currentEmail;

  static final Map<String, _DummyUser> _users = {
    AppConfig.demoPublicEmail: _DummyUser(
      AppConfig.demoPublicEmail,
      AppConfig.demoPublicPassword,
      'Rania Putri',
      AppConstants.rolePublic,
    ),
    AppConfig.demoResearcherEmail: _DummyUser(
      AppConfig.demoResearcherEmail,
      AppConfig.demoResearcherPassword,
      'Dr. Dimas Pratama',
      AppConstants.roleResearcher,
    ),
    // Akun kompatibilitas lama
    'demo@malaria.app': _DummyUser(
      'demo@malaria.app',
      '123456',
      'Dr. Dimas Pratama',
      AppConstants.roleResearcher,
    ),
  };

  static final List<ScanRecord> scans = _seedScans();
  static final List<Patient> patients = _seedPatients();
  static final List<ResearchNote> researchNotes = _seedResearchNotes();

  // ---------------- Auth ----------------

  static void signIn(String email, String password) {
    final u = _users[email.trim().toLowerCase()];
    if (u == null || u.password != password) {
      throw Exception('Email atau kata sandi tidak sesuai.');
    }
    currentEmail = u.email;
    loggedIn.value = true;
    profileRevision.value++;
  }

  static void signUp(
    String fullName,
    String email,
    String password,
    String role,
  ) {
    final key = email.trim().toLowerCase();
    if (_users.containsKey(key)) {
      throw Exception('Email sudah terdaftar. Silakan masuk.');
    }
    final normalizedRole = AppConstants.allowedRoles.contains(role)
        ? role
        : AppConstants.rolePublic;
    _users[key] = _DummyUser(key, password, fullName.trim(), normalizedRole);
    currentEmail = key;
    loggedIn.value = true;
    profileRevision.value++;
  }

  static void signOut() {
    currentEmail = null;
    loggedIn.value = false;
    profileRevision.value++;
  }

  static UserProfile? profile() {
    final u = _users[currentEmail];
    if (u == null) return null;
    return UserProfile(id: u.email, fullName: u.fullName, role: u.role);
  }

  static void updateProfile(String fullName, String role) {
    final u = _users[currentEmail];
    if (u == null) return;
    u.fullName = fullName.trim();
    if (AppConstants.allowedRoles.contains(role)) {
      u.role = role;
    }
    profileRevision.value++;
  }

  static void updatePassword(String newPassword) {
    final u = _users[currentEmail];
    if (u != null) u.password = newPassword;
  }

  // ---------------- Scan ----------------

  static ScanRecord addScan({
    required Uint8List imageBytes,
    required Uint8List? maskBytes,
    required Map<String, dynamic> backendResponse,
    required String method,
    required String classifier,
    String? sampleCode,
    String? notes,
  }) {
    final rec = ScanRecord(
      id: 'dummy-${DateTime.now().microsecondsSinceEpoch}',
      userId: currentEmail ?? 'dummy',
      method: method,
      classifier: classifier,
      prediction: (backendResponse['prediction'] ?? 'Uninfected').toString(),
      confidence: (backendResponse['confidence'] as num?)?.toDouble() ?? 0,
      maskStatus: backendResponse['mask_status']?.toString(),
      isProductionModel: backendResponse['is_production_model'] == true,
      features: Map<String, dynamic>.from(
        (backendResponse['features'] as Map?) ?? const {},
      ),
      timing: Map<String, dynamic>.from(
        (backendResponse['timing'] as Map?) ?? const {},
      ),
      sampleCode: (sampleCode == null || sampleCode.trim().isEmpty)
          ? null
          : sampleCode.trim(),
      notes: (notes == null || notes.trim().isEmpty) ? null : notes.trim(),
      createdAt: DateTime.now(),
      imageBytes: imageBytes,
      maskBytes: maskBytes,
    );
    scans.insert(0, rec);
    return rec;
  }

  // ---------------- Seed Data ----------------

  static List<ResearchNote> _seedResearchNotes() {
    final now = DateTime.now();
    return [
      ResearchNote(
        id: 'res-seed-1',
        userId: 'dummy',
        title: 'Evaluasi Stabilitas Klaster CIE Lab pada Fase Ring',
        category: 'Evaluasi Segmentasi',
        summary:
            'Perbandingan kualitas mask P1 K-Means terhadap B1 Otsu pada slide Giemsa pH 7.2.',
        methodology:
            'Pipeline P1 K-Means (k=3) di ruang warna CIE L*a*b* dengan morfologi closing radius 3px dan klasifier SVM RBF.',
        observation:
            'Bintik kromatin P. falciparum terisolasi dengan kontras GLCM 19.42 tanpa tercampur stroma eritrosit pucat.',
        linkedScanId: 'dummy-seed-0',
        linkedSampleCode: 'SLD-MAL-4029',
        createdAt: now.subtract(const Duration(days: 1)),
        updatedAt: now.subtract(const Duration(hours: 6)),
      ),
      ResearchNote(
        id: 'res-seed-2',
        userId: 'dummy',
        title: 'Analisis False-Positive pada Artefak Howell-Jolly Body',
        category: 'Validasi Spesifisitas',
        summary:
            'Pengujian spesifisitas model terhadap sisa debris nukleus pada eritrosit non-terinfeksi.',
        methodology:
            'Ekstraksi fitur tekstur GLCM Homogeneity dan sirkularitas pada sampel kontrol tantangan SLD-MAL-4027.',
        observation:
            'Model berhasil mengklasifikasikan sampel sebagai Uninfected dengan tingkat keyakinan 93.1%. Diperlukan sampel tambahan pada pencahayaan rendah.',
        linkedScanId: 'dummy-seed-3',
        linkedSampleCode: 'SLD-MAL-4027',
        createdAt: now.subtract(const Duration(days: 3)),
        updatedAt: now.subtract(const Duration(days: 2)),
      ),
    ];
  }

  static List<Patient> _seedPatients() {
    final now = DateTime.now();
    Patient p(
      int i,
      String rm,
      String name,
      int age,
      String g,
      String c,
      int days,
    ) => Patient(
      id: 'dummy-p-seed-$i',
      userId: 'dummy',
      medicalRecordNo: rm,
      fullName: name,
      age: age,
      gender: g,
      complaint: c,
      createdAt: now.subtract(Duration(days: days)),
    );
    return [
      p(1, 'RM-0004', 'Dewi Lestari', 8, 'P', 'Demam tinggi dan lemas sejak 2 hari.', 1),
      p(2, 'RM-0003', 'Andi Wijaya', 45, 'L', 'Kontrol setelah pengobatan malaria.', 3),
      p(3, 'RM-0002', 'Siti Aminah', 27, 'P', 'Demam, sakit kepala; riwayat perjalanan ke daerah endemis.', 6),
      p(4, 'RM-0001', 'Budi Santoso', 34, 'L', 'Demam menggigil berulang selama 3 hari.', 9),
    ];
  }

  static List<ScanRecord> _seedScans() {
    final now = DateTime.now();
    final samples = MockAnalysisRepository.presetSamples;
    final combos = <(int, SegmentationMethod, ClassifierType, String?, int)>[
      (0, SegmentationMethod.p1, ClassifierType.svm, 'SLD-MAL-4029', 0),
      (2, SegmentationMethod.p1, ClassifierType.svm, 'SLD-MAL-4028', 1),
      (1, SegmentationMethod.b2, ClassifierType.knn, 'SLD-MAL-4030', 2),
      (3, SegmentationMethod.b1, ClassifierType.svm, 'SLD-MAL-4027', 3),
      (0, SegmentationMethod.b0, ClassifierType.svm, 'SLD-MAL-4026', 5),
      (2, SegmentationMethod.p1, ClassifierType.knn, 'SLD-MAL-4031', 8),
    ];

    final list = <ScanRecord>[];
    for (var i = 0; i < combos.length; i++) {
      final (sIdx, method, clf, code, daysAgo) = combos[i];
      final r = MockAnalysisRepository.evaluate(
        specimen: samples[sIdx],
        method: method,
        classifier: clf,
      );
      list.add(
        ScanRecord(
          id: 'dummy-seed-$i',
          userId: 'dummy',
          sampleCode: code,
          notes: i == 0
              ? 'Sampel apusan darah tipis 100x oil immersion, fase ring.'
              : null,
          method: method.code,
          classifier: clf.code,
          prediction: r.predictedClass.isInfected
              ? 'Parasitized'
              : 'Uninfected',
          confidence: r.confidence,
          maskStatus: r.maskStatus,
          isProductionModel: false,
          features: {
            'shape': {
              'area': r.shape.area,
              'perimeter': r.shape.perimeter,
              'circularity': r.shape.circularity,
              'area_ratio': r.shape.areaRatio,
            },
            'color': {
              'mean_l': r.colorTexture.meanL,
              'std_l': r.colorTexture.stdL,
              'mean_a': r.colorTexture.meanA,
              'mean_b_ch': r.colorTexture.meanB,
            },
            'texture': {
              'glcm_contrast': r.colorTexture.glcmContrast,
              'glcm_homogeneity': r.colorTexture.glcmHomogeneity,
              'glcm_energy': r.colorTexture.glcmEnergy,
              'lbp_energy': r.colorTexture.lbpEnergy,
            },
          },
          timing: {
            'preprocessing_ms': r.latency.prepAndSegMs,
            'inference_ms': r.latency.classificationMs,
            'total_ms': r.latency.totalMs,
          },
          createdAt: now.subtract(Duration(days: daysAgo, hours: i * 2)),
        ),
      );
    }
    return list;
  }

  static Map<String, dynamic> responseFromAnalysis(
    SegmentationAnalysisResult r,
  ) {
    return {
      'prediction': r.predictedClass.isInfected ? 'Parasitized' : 'Uninfected',
      'confidence': r.confidence,
      'mask_status': r.maskStatus,
      'is_production_model': false,
      'features': {
        'shape': {
          'area': r.shape.area,
          'perimeter': r.shape.perimeter,
          'circularity': r.shape.circularity,
          'area_ratio': r.shape.areaRatio,
        },
        'color': {
          'mean_l': r.colorTexture.meanL,
          'std_l': r.colorTexture.stdL,
          'mean_a': r.colorTexture.meanA,
          'mean_b_ch': r.colorTexture.meanB,
        },
        'texture': {
          'glcm_contrast': r.colorTexture.glcmContrast,
          'glcm_homogeneity': r.colorTexture.glcmHomogeneity,
          'glcm_energy': r.colorTexture.glcmEnergy,
          'lbp_energy': r.colorTexture.lbpEnergy,
        },
      },
      'timing': {
        'preprocessing_ms': r.latency.prepAndSegMs,
        'inference_ms': r.latency.classificationMs,
        'total_ms': r.latency.totalMs,
      },
    };
  }

  static Map<String, Map<String, dynamic>> compareDummy(String classifier) {
    final clf = classifier == 'knn' ? ClassifierType.knn : ClassifierType.svm;
    final sample = MockAnalysisRepository.presetSamples[0];
    final out = <String, Map<String, dynamic>>{};
    for (final m in SegmentationMethod.values) {
      final r = MockAnalysisRepository.evaluate(
        specimen: sample,
        method: m,
        classifier: clf,
      );
      out[m.code] = {
        'prediction': r.predictedClass.isInfected
            ? 'Parasitized'
            : 'Uninfected',
        'confidence': r.confidence,
        'mask_base64': null,
        'features': {
          'shape': {'area': r.shape.area, 'circularity': r.shape.circularity},
          'texture': {'glcm_contrast': r.colorTexture.glcmContrast},
        },
        'timing': {'total_ms': r.latency.totalMs},
      };
    }
    return out;
  }
}
