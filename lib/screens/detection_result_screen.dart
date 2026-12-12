import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/constants/app_constants.dart';
import '../core/theme/app_theme.dart';
import '../models/scan_record.dart';
import '../models/segmentation_result.dart';
import '../services/image_quality_service.dart';
import '../services/scan_service.dart';
import '../shared/components/app_components.dart';
import '../widgets/feature_breakdown_card.dart';
import '../widgets/mask_split_inspector.dart';
import 'research_note_form_screen.dart';

class DetectionResultScreen extends StatefulWidget {
  final SegmentationAnalysisResult analysis;
  final Uint8List? imageBytes;
  final Uint8List? maskBytes;
  final ImageQualityReport? qualityReport;
  final String? fileName;
  final bool isSimulation;
  final DateTime analyzedAt;

  const DetectionResultScreen({
    super.key,
    required this.analysis,
    this.imageBytes,
    this.maskBytes,
    this.qualityReport,
    this.fileName,
    required this.isSimulation,
    required this.analyzedAt,
  });

  @override
  State<DetectionResultScreen> createState() => _DetectionResultScreenState();
}

class _DetectionResultScreenState extends State<DetectionResultScreen> {
  final _codeCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  final _tagCtrl = TextEditingController();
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

  Future<void> _exportJson() async {
    final payload = {
      'app': AppConstants.appName,
      'analyzed_at': widget.analyzedAt.toIso8601String(),
      'sample_code': _codeCtrl.text.trim(),
      'tag': _tagCtrl.text.trim(),
      'notes': _notesCtrl.text.trim(),
      'prediction': widget.analysis.predictedClass.isInfected
          ? 'Parasitized'
          : 'Uninfected',
      'confidence_score': widget.analysis.confidence,
      'method': widget.analysis.method.fullTitle,
      'classifier': widget.analysis.classifier.label,
      'mode': widget.isSimulation
          ? 'Simulasi'
          : (widget.analysis.isProductionModel
                ? 'Model Produksi'
                : 'Heuristik Backend'),
      'image_metadata': widget.qualityReport != null
          ? {
              'file_name': widget.fileName,
              'resolution': widget.qualityReport!.resolutionText,
              'size': widget.qualityReport!.sizeText,
              'format': widget.qualityReport!.formatLabel,
            }
          : null,
      'disclaimer': AppConstants.aiDisclaimerShort,
      'features': {
        'shape': {
          'area': widget.analysis.shape.area,
          'perimeter': widget.analysis.shape.perimeter,
          'circularity': widget.analysis.shape.circularity,
          'area_ratio': widget.analysis.shape.areaRatio,
        },
        'color_texture': {
          'mean_l': widget.analysis.colorTexture.meanL,
          'std_l': widget.analysis.colorTexture.stdL,
          'mean_a': widget.analysis.colorTexture.meanA,
          'glcm_contrast': widget.analysis.colorTexture.glcmContrast,
          'glcm_homogeneity': widget.analysis.colorTexture.glcmHomogeneity,
          'lbp_energy': widget.analysis.colorTexture.lbpEnergy,
        },
      },
    };
    await Clipboard.setData(
      ClipboardData(text: const JsonEncoder.withIndent('  ').convert(payload)),
    );
    if (mounted) {
      showAppSnackBar(
        context,
        'Laporan hasil analisis (JSON) disalin ke papan klip.',
        isSuccess: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isInfected = widget.analysis.predictedClass.isInfected;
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
            tooltip: 'Ekspor hasil (JSON)',
            icon: const Icon(Icons.download_outlined, size: 22),
            onPressed: _exportJson,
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
                        color: AppColors.deepNavy,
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
                        color: AppColors.blueTint,
                        borderRadius: AppRadius.buttonRadius,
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
                                  color: AppColors.primaryBlue,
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
                              valueColor: const AlwaysStoppedAnimation<Color>(
                                AppColors.primaryBlue,
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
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
                    _MetaRow(
                      label: 'Waktu Analisis',
                      value: formatDateTime(widget.analyzedAt),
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
                backendMaskBytes: widget.maskBytes,
              ),
              if (q != null) ...[
                const SizedBox(height: AppSpacing.sm),
                AppCard(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    children: [
                      if (widget.fileName != null)
                        _MetaRow(label: 'Berkas', value: widget.fileName!),
                      const SizedBox(height: 4),
                      _MetaRow(label: 'Resolusi', value: q.resolutionText),
                      const SizedBox(height: 4),
                      _MetaRow(
                        label: 'Format & Ukuran',
                        value: '${q.formatLabel} • ${q.sizeText}',
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.sectionGap),

              // C. TECHNICAL ANALYSIS (DESIGN.md 9.7)
              Text(
                'Analisis Teknis',
                style: AppTextStyles.h4.copyWith(color: AppColors.deepNavy),
              ),
              const SizedBox(height: AppSpacing.sm),
              AppCard(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  children: [
                    _MetaRow(
                      label: 'Versi Model',
                      value:
                          '${widget.analysis.method.fullTitle} • ${widget.analysis.classifier.label}',
                    ),
                    const SizedBox(height: 6),
                    _MetaRow(
                      label: 'Status Masker',
                      value: widget.analysis.maskStatus.isNotEmpty
                          ? widget.analysis.maskStatus
                          : '-',
                    ),
                    const SizedBox(height: 6),
                    _MetaRow(
                      label: 'Mode Model',
                      value: widget.isSimulation
                          ? 'Simulasi'
                          : (widget.analysis.isProductionModel
                                ? 'Model Produksi (.pkl)'
                                : 'Heuristik Backend'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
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
              AppSecondaryButton(
                label: 'Buat / Ubah Catatan Penelitian',
                icon: Icons.note_add_outlined,
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => ResearchNoteFormScreen(
                        initialScanId: _savedRecord?.id,
                        initialSampleCode: _codeCtrl.text.trim(),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: AppOutlinedButton(
                      label: 'Ekspor Hasil',
                      icon: Icons.download_outlined,
                      onPressed: _exportJson,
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

class _MetaRow extends StatelessWidget {
  final String label;
  final String value;
  const _MetaRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('$label: ', style: AppTextStyles.caption),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: AppTextStyles.caption.copyWith(
              color: AppColors.deepNavy,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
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
