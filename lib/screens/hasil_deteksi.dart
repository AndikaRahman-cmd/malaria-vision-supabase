import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../core/konstanta.dart';
import '../core/tema/tema.dart';
import '../models/riwayat_scan.dart';
import '../models/hasil_analisis.dart';
import '../services/preferensi.dart';
import '../services/cek_gambar.dart';
import '../services/ekspor_csv.dart';
import '../services/riwayat_service.dart';
import '../widgets/komponen.dart';
import '../widgets/kartu_fitur.dart';
import '../widgets/pembanding_citra.dart';
import '../widgets/widget_riset.dart';

class DetectionResultScreen extends StatefulWidget {
  final SegmentationAnalysisResult analysis;
  final Uint8List? imageBytes;
  final Uint8List? maskBytes;
  final Uint8List? preprocessedClaheBytes;
  final Uint8List? contourOverlayBytes;
  final ImageQualityReport? qualityReport;
  final String? fileName;
  final bool isSimulation;
  final DateTime analyzedAt;
  final String? heroTag;

  const DetectionResultScreen({
    super.key,
    required this.analysis,
    this.imageBytes,
    this.maskBytes,
    this.preprocessedClaheBytes,
    this.contourOverlayBytes,
    this.qualityReport,
    this.fileName,
    required this.isSimulation,
    required this.analyzedAt,
    this.heroTag,
  });

  @override
  State<DetectionResultScreen> createState() => _DetectionResultScreenState();
}

class _DetectionResultScreenState extends State<DetectionResultScreen> {
  final _codeCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  final _tagCtrl = TextEditingController();
  String? _groundTruth; // null | 'Parasitized' | 'Uninfected'
  bool _saving = false;
  ScanRecord? _savedRecord;

  @override
  void initState() {
    super.initState();
    _codeCtrl.text = widget.analysis.specimen.id.startsWith('UPLOAD-')
        ? 'SMP-${widget.analyzedAt.millisecondsSinceEpoch % 10000}'
        : widget.analysis.specimen.id;
  }

  @override
  void dispose() {
    _codeCtrl.dispose();
    _notesCtrl.dispose();
    _tagCtrl.dispose();
    super.dispose();
  }

  // [CRUD - CREATE] Simpan hasil deteksi + gambar ke Supabase via ScanService.save()
  Future<void> _saveToHistory() async {
    if (_saving || _savedRecord != null) return;
    setState(() => _saving = true);
    try {
      final resp =
          widget.analysis.rawResponse ??
          _responseFromAnalysis(widget.analysis);
      final combinedNotes = [
        if (_tagCtrl.text.trim().isNotEmpty) '[${_tagCtrl.text.trim()}]',
        if (_notesCtrl.text.trim().isNotEmpty) _notesCtrl.text.trim(),
      ].join(' ');
      final rec = await ScanService.save(
        imageBytes: widget.imageBytes ?? Uint8List(0),
        maskBytes: widget.maskBytes,
        backendResponse: resp,
        method: widget.analysis.method.code,
        classifier: widget.analysis.classifier.code,
        sampleCode: _codeCtrl.text,
        notes: combinedNotes,
        groundTruth: _groundTruth,
      );
      if (!mounted) return;
      setState(() => _savedRecord = rec);
      showAppSnackBar(
        context,
        'Rekaman hasil analisis disimpan ke Riwayat.',
        isSuccess: true,
      );
    } catch (e) {
      if (mounted) {
        showAppSnackBar(context, 'Gagal menyimpan riwayat: $e', isError: true);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _exportReport() async {
    final anonymize = await AppPreferences.isAnonymizeExportEnabled();
    final raw = widget.analysis.rawResponse;
    final rawFeatures = raw?['features'];
    final sampleCode = _codeCtrl.text.trim().isEmpty
        ? 'Sampel_Malaria'
        : _codeCtrl.text.trim();
    final predictionLabel = widget.analysis.predictedClass.isInfected
        ? 'Parasitized'
        : 'Uninfected';
    final featuresMap = rawFeatures is Map && rawFeatures.isNotEmpty
        ? Map<String, dynamic>.from(rawFeatures)
        : <String, dynamic>{
            'shape': {
              'area': widget.analysis.shape.area,
              'perimeter': widget.analysis.shape.perimeter,
              'circularity': widget.analysis.shape.circularity,
              'area_ratio': widget.analysis.shape.areaRatio,
            },
            'color': {
              'mean_l': widget.analysis.colorTexture.meanL,
              'std_l': widget.analysis.colorTexture.stdL,
              'mean_a': widget.analysis.colorTexture.meanA,
              'mean_b_ch': widget.analysis.colorTexture.meanB,
            },
            'texture': {
              'glcm_contrast': widget.analysis.colorTexture.glcmContrast,
              'glcm_homogeneity': widget.analysis.colorTexture.glcmHomogeneity,
              'glcm_energy': widget.analysis.colorTexture.glcmEnergy,
              'lbp_energy': widget.analysis.colorTexture.lbpEnergy,
            },
          };
    final timingMap = raw?['timing'] is Map
        ? Map<String, dynamic>.from(raw!['timing'] as Map)
        : <String, dynamic>{
            'preprocessing_ms': widget.analysis.latency.prepAndSegMs,
            'feature_extraction_ms': widget.analysis.latency.featureExtractionMs,
            'inference_ms': widget.analysis.latency.classificationMs,
            'total_ms': widget.analysis.latency.totalMs,
          };

    final tempRecord = ScanRecord(
      id: _savedRecord?.id ?? 'unsaved',
      userId: _savedRecord?.userId ?? '',
      sampleCode: sampleCode,
      notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
      method: widget.analysis.method.code,
      classifier: widget.analysis.classifier.code,
      prediction: predictionLabel,
      confidence: widget.analysis.confidence,
      maskStatus: widget.analysis.maskStatus,
      isProductionModel: widget.analysis.isProductionModel,
      features: featuresMap,
      timing: {
        ...timingMap,
        if (widget.analysis.decisionScore != null)
          'decision_score': widget.analysis.decisionScore,
        if (widget.analysis.confidenceLevel != null)
          'confidence_level': widget.analysis.confidenceLevel,
        if (_groundTruth != null) 'ground_truth': _groundTruth,
      },
      createdAt: widget.analyzedAt,
    );

    final baseName =
        'CytoMal_${anonymize ? 'ANON' : sampleCode}_${ReportExportService.fileTimestamp(widget.analyzedAt)}';

    if (!mounted) return;
    await ReportExportService.showCsvExportSheet(
      context,
      records: [tempRecord],
      baseFileName: baseName,
      anonymized: anonymize,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isInfected = widget.analysis.predictedClass.isInfected;
    final statusAccent = isInfected ? AppColors.danger : AppColors.success;
    final statusTint = isInfected ? AppColors.dangerTint : AppColors.successTint;
    final confidence = widget.analysis.confidence.toStringAsFixed(1);
    final q = widget.qualityReport;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Hasil Deteksi'),
        leading: IconButton(
          tooltip: 'Kembali',
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 19),
          onPressed: () => Navigator.of(context).pop(false),
        ),
        actions: [
          IconButton(
            tooltip: 'Ekspor laporan (CSV)',
            icon: const Icon(Icons.download_outlined, size: 22),
            onPressed: _exportReport,
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.pageHorizontal,
            AppSpacing.sm,
            AppSpacing.pageHorizontal,
            AppSpacing.xxxl,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (widget.isSimulation) ...[
                AppCard(
                  color: AppColors.warningTint,
                  borderColor: AppColors.warning.withValues(alpha: 0.4),
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.science_outlined,
                        size: 18,
                        color: AppColors.warning,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          'Mode Simulasi: Server backend belum terhubung, data ditampilkan sebagai contoh evaluasi pipeline.',
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.deepNavy,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
              ],

              // A. MAIN RESULT (DESIGN.md 9.7)
              AppCard(
                padding: const EdgeInsets.all(AppSpacing.xl),
                borderColor: statusAccent.withValues(alpha: 0.28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        isInfected
                            ? AppStatusBadge.parasitized(technical: true)
                            : AppStatusBadge.uninfected(technical: true),
                        AppStatusBadge.info('Selesai'),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      widget.analysis.predictedClass.label,
                      style: AppTextStyles.h2.copyWith(
                        color: statusAccent,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isInfected
                          ? 'Terindikasi pola parasit malaria pada citra sel'
                          : 'Tidak terdeteksi pola parasit pada citra sel',
                      style: AppTextStyles.body.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        color: statusTint,
                        borderRadius: AppRadius.buttonRadius,
                        border: Border.all(
                          color: statusAccent.withValues(alpha: 0.2),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Skor Keyakinan Model',
                                style: AppTextStyles.label.copyWith(
                                  color: AppColors.deepNavy,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                '$confidence%',
                                style: AppTextStyles.h4.copyWith(
                                  color: statusAccent,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          ClipRRect(
                            borderRadius: AppRadius.circularRadius,
                            child: LinearProgressIndicator(
                              value: (widget.analysis.confidence / 100.0).clamp(
                                0.0,
                                1.0,
                              ),
                              minHeight: 7,
                              backgroundColor: AppColors.surface,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                statusAccent,
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          if (widget.analysis.decisionScore != null) ...[
                            Text(
                              'Margin Linear SVM: ${widget.analysis.decisionScore! >= 0 ? '+' : ''}${widget.analysis.decisionScore!.toStringAsFixed(4)}'
                              '${widget.analysis.confidenceLevel != null ? ' • Kategori: ${widget.analysis.confidenceLevel}' : ''}',
                              style: AppTextStyles.caption.copyWith(
                                color: AppColors.deepNavy,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 4),
                          ],
                          Text(
                            'Skor keyakinan model tidak setara dengan probabilitas infeksi.',
                            style: AppTextStyles.small.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    KeyValueRow(
                      label: 'Waktu Analisis',
                      value: formatDateTime(widget.analyzedAt),
                      showColon: true,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),

              // B. IMAGE INFORMATION (DESIGN.md 9.7)
              Text(
                'Informasi Citra',
                style: AppTextStyles.h4.copyWith(color: AppColors.deepNavy),
              ),
              const SizedBox(height: AppSpacing.sm),
              MaskSplitInspector(
                analysis: widget.analysis,
                customImageBytes: widget.imageBytes,
                preprocessedClaheBytes: widget.preprocessedClaheBytes,
                backendMaskBytes: widget.maskBytes,
                contourOverlayBytes: widget.contourOverlayBytes,
                heroTag: widget.heroTag,
              ),
              if (q != null) ...[
                const SizedBox(height: AppSpacing.sm),
                AppCard(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    children: [
                      if (widget.fileName != null)
                        KeyValueRow(
                          label: 'Berkas',
                          value: widget.fileName!,
                          showColon: true,
                        ),
                      const SizedBox(height: 4),
                      KeyValueRow(
                        label: 'Resolusi',
                        value: q.resolutionText,
                        showColon: true,
                      ),
                      const SizedBox(height: 4),
                      KeyValueRow(
                        label: 'Format & Ukuran',
                        value: '${q.formatLabel} • ${q.sizeText}',
                        showColon: true,
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.sectionGap),

              // C. TECHNICAL ANALYSIS (DESIGN.md 9.7)
              Text(
                'Analisis Teknis & Interpretasi AI',
                style: AppTextStyles.h4.copyWith(color: AppColors.deepNavy),
              ),
              const SizedBox(height: AppSpacing.sm),
              FeatureBreakdownCard(analysis: widget.analysis),
              const SizedBox(height: AppSpacing.sectionGap),

              // Responsible AI Disclaimer (DESIGN.md 9.7 & 14)
              AppCard(
                color: AppColors.infoTint,
                borderColor: AppColors.softBlue.withValues(alpha: 0.5),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.info_outline_rounded,
                      size: 20,
                      color: AppColors.primaryBlue,
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Text(
                        AppConstants.aiDisclaimerFull,
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.deepNavy,
                          height: 1.45,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.sectionGap),

              // D. RESEARCH DOCUMENTATION (DESIGN.md 9.7)
              Text(
                'Dokumentasi Penelitian',
                style: AppTextStyles.h4.copyWith(color: AppColors.deepNavy),
              ),
              const SizedBox(height: AppSpacing.sm),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppInputField(
                      label: 'Kode Sampel',
                      hint: 'Contoh: SLD-MAL-4032',
                      controller: _codeCtrl,
                      readOnly: _savedRecord != null,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      'Label Aktual / Ground Truth (Opsional)',
                      style: AppTextStyles.label.copyWith(
                        color: AppColors.deepNavy,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Isi label mikroskopis aktual untuk menghitung Akurasi & Confusion Matrix otomatis di Beranda.',
                      style: AppTextStyles.small,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    GroundTruthSelector(
                      value: _groundTruth,
                      enabled: _savedRecord == null,
                      onChanged: (v) => setState(() => _groundTruth = v),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppInputField(
                      label: 'Tag / Kategori (Opsional)',
                      hint: 'Contoh: Fase Ring, Giemsa 100x',
                      controller: _tagCtrl,
                      readOnly: _savedRecord != null,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppInputField(
                      label: 'Catatan & Pengamatan Peneliti',
                      hint: 'Tulis pengamatan morfologi sel atau catatan riset...',
                      controller: _notesCtrl,
                      maxLines: 3,
                      readOnly: _savedRecord != null,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),

              // E. ACTIONS (DESIGN.md 9.7)
              AppPrimaryButton(
                label: _savedRecord != null
                    ? 'Tersimpan di Riwayat'
                    : 'Simpan Rekaman',
                icon: _savedRecord != null
                    ? Icons.check_circle_outline_rounded
                    : Icons.bookmark_add_outlined,
                loading: _saving,
                onPressed: _savedRecord != null ? null : _saveToHistory,
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: AppOutlinedButton(
                      label: 'Ekspor CSV',
                      icon: Icons.download_outlined,
                      onPressed: _exportReport,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: AppOutlinedButton(
                      label: 'Ke Riwayat',
                      icon: Icons.history_rounded,
                      onPressed: () => Navigator.of(context).pop(true),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Menyusun payload riwayat bila respons mentah backend tidak tersedia.
Map<String, dynamic> _responseFromAnalysis(SegmentationAnalysisResult r) {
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
      'feature_extraction_ms': r.latency.featureExtractionMs,
      'inference_ms': r.latency.classificationMs,
      'total_ms': r.latency.totalMs,
    },
  };
}
