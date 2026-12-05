import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/constants/app_constants.dart';
import '../core/theme/app_theme.dart';
import '../models/scan_record.dart';
import '../models/segmentation_result.dart';
import '../services/dummy_store.dart';
import '../services/scan_service.dart';
import '../shared/components/app_components.dart';
import '../widgets/feature_breakdown_card.dart';
import '../widgets/mask_split_inspector.dart';
import 'research_note_form_screen.dart';

/// Halaman Hasil Deteksi AI sesuai DESIGN.md 9.7.
/// Membedakan penyajian untuk Masyarakat Umum (bahasa sederhana) dan Peneliti (detail teknis).
class DetectionResultScreen extends StatefulWidget {
  final SegmentationAnalysisResult analysis;
  final Uint8List? imageBytes;
  final Uint8List? maskBytes;
  final Uint8List? contourOverlayBytes;
  final bool isResearcher;
  final bool isSimulation;
  final DateTime analyzedAt;

  const DetectionResultScreen({
    super.key,
    required this.analysis,
    this.imageBytes,
    this.maskBytes,
    this.contourOverlayBytes,
    required this.isResearcher,
    required this.isSimulation,
    required this.analyzedAt,
  });

  @override
  State<DetectionResultScreen> createState() => _DetectionResultScreenState();
}

class _DetectionResultScreenState extends State<DetectionResultScreen> {
  final _codeCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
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
    super.dispose();
  }

  Future<void> _saveToHistory() async {
    if (_saving || _savedRecord != null) return;
    setState(() => _saving = true);
    try {
      final resp =
          widget.analysis.rawResponse ??
          DummyStore.responseFromAnalysis(widget.analysis);
      final rec = await ScanService.save(
        imageBytes: widget.imageBytes ?? Uint8List(0),
        maskBytes: widget.maskBytes,
        backendResponse: resp,
        method: widget.analysis.method.code,
        classifier: widget.analysis.classifier.code,
        sampleCode: _codeCtrl.text,
        notes: _notesCtrl.text,
      );
      if (!mounted) return;
      setState(() => _savedRecord = rec);
      showAppSnackBar(
        context,
        'Hasil analisis berhasil disimpan ke Riwayat.',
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
      'pipeline': 'P1 + SVM',
      'prediction': widget.analysis.predictedClass.isInfected
          ? 'Parasitized'
          : 'Uninfected',
      'confidence_score': widget.analysis.confidence,
      if (widget.analysis.decisionScore != null)
        'decision_score': widget.analysis.decisionScore,
      if (widget.analysis.confidenceLevel != null)
        'confidence_level': widget.analysis.confidenceLevel,
      'method': widget.analysis.method.fullTitle,
      'classifier': widget.analysis.classifier.label,
      'mode': widget.isSimulation
          ? 'Simulasi'
          : (widget.analysis.isProductionModel
                ? 'Model Produksi (malaria_p1_svm.joblib)'
                : 'Heuristik Backend'),
      'disclaimer': AppConstants.aiDisclaimerShort,
      'features':
          widget.analysis.rawResponse?['features'] ??
          {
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
        'Ringkasan data analisis (JSON) disalin ke papan klip.',
        isSuccess: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isInfected = widget.analysis.predictedClass.isInfected;
    final confidence = widget.analysis.confidence.toStringAsFixed(1);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Hasil Analisis AI'),
        leading: IconButton(
          tooltip: 'Kembali',
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 19),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          if (widget.isResearcher)
            IconButton(
              tooltip: 'Ekspor ringkasan JSON',
              icon: const Icon(Icons.ios_share_rounded, size: 20),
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
              // Label mode simulasi secara jujur jika bukan dari backend real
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
                          'Mode Simulasi: Server AI belum terhubung, hasil ditampilkan sebagai contoh evaluasi pipeline.',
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

              // 1. Citra yang dianalisis (Peneliti dapat melihat split Mask & Kontur P1 berlabel jelas)
              if (widget.isResearcher)
                MaskSplitInspector(
                  analysis: widget.analysis,
                  customImageBytes: widget.imageBytes,
                  backendMaskBytes: widget.maskBytes,
                  contourOverlayBytes: widget.contourOverlayBytes,
                )
              else
                AppCard(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
                        child: Text(
                          'Citra Sampel yang Dianalisis',
                          style: AppTextStyles.caption.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      RecordImage(
                        bytes: widget.imageBytes,
                        isParasitized: isInfected,
                        width: double.infinity,
                        height: 210,
                        radius: AppRadius.button,
                        fit: BoxFit.contain,
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: AppSpacing.lg),

              // 2. Ringkasan Hasil Prediksi (tidak hanya mengandalkan warna!)
              AppCard(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        isInfected
                            ? AppStatusBadge.parasitized(
                                technical: widget.isResearcher,
                              )
                            : AppStatusBadge.uninfected(
                                technical: widget.isResearcher,
                              ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      isInfected
                          ? 'Terindikasi Pola Parasit Malaria'
                          : 'Tidak Terdeteksi Indikasi Parasit',
                      style: AppTextStyles.h3.copyWith(
                        color: AppColors.deepNavy,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),

                    // Confidence score dengan penjelasan jujur (DESIGN.md 9.7)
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
                                'Tingkat Keyakinan Model',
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
                          if (widget.analysis.decisionScore != null) ...[
                            Text(
                              'Skor Margin SVM: ${widget.analysis.decisionScore! >= 0 ? '+' : ''}${widget.analysis.decisionScore!.toStringAsFixed(4)}'
                              '${widget.analysis.confidenceLevel != null ? ' • Kategori: ${widget.analysis.confidenceLevel}' : ''}',
                              style: AppTextStyles.small.copyWith(
                                color: AppColors.deepNavy,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 4),
                          ],
                          Text(
                            'Skor ini adalah tingkat keyakinan model terhadap klasifikasi citra, bukan probabilitas diagnosis medis.',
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
                    const SizedBox(height: 6),
                    _MetaRow(
                      label: 'Model AI',
                      value:
                          '${widget.analysis.method.shortLabel} • ${widget.analysis.classifier.label}',
                    ),
                    const SizedBox(height: 6),
                    _MetaRow(
                      label: 'Sumber Inferensi',
                      value: widget.isSimulation
                          ? 'Simulasi (Server Offline)'
                          : 'API P1 + SVM (Terlatih)',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),

              // 3. Penjelasan & Tindak Lanjut (Masyarakat Umum) vs Detail Teknis (Peneliti)
              if (!widget.isResearcher) ...[
                AppCard(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Penjelasan Hasil',
                        style: AppTextStyles.bodySemiBold.copyWith(
                          color: AppColors.deepNavy,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        isInfected
                            ? 'Model AI menemukan pola visual pada citra sel darah yang menyerupai indikasi parasit malaria. Pemeriksaan konfirmasi oleh tenaga kesehatan sangat dianjurkan.'
                            : 'Model AI tidak menemukan pola parasit malaria yang dominan pada citra yang diunggah. Namun, hasil ini belum dapat memastikan seseorang bebas dari malaria.',
                        style: AppTextStyles.body.copyWith(
                          color: AppColors.textSecondary,
                          height: 1.55,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Text(
                        'Rekomendasi Tindak Lanjut',
                        style: AppTextStyles.bodySemiBold.copyWith(
                          color: AppColors.deepNavy,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      const _StepBullet(
                        text:
                            'Kunjungi dokter, puskesmas, atau laboratorium klinis untuk pemeriksaan konfirmasi resmi.',
                      ),
                      const _StepBullet(
                        text:
                            'Bawa riwayat gejala (demam, menggigil, sakit kepala) serta riwayat perjalanan bila ada.',
                      ),
                      const _StepBullet(
                        text:
                            'Jangan memulai atau menghentikan pengobatan malaria tanpa anjuran dokter.',
                      ),
                    ],
                  ),
                ),
              ] else ...[
                FeatureBreakdownCard(analysis: widget.analysis),
              ],
              const SizedBox(height: AppSpacing.lg),

              // 4. Peringatan Medis Wajib (DESIGN.md 9.7)
              AppCard(
                color: AppColors.infoTint,
                borderColor: AppColors.softBlue.withValues(alpha: 0.5),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.health_and_safety_outlined,
                      size: 22,
                      color: AppColors.primaryBlue,
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Penting: Bukan Diagnosis Medis',
                            style: AppTextStyles.label.copyWith(
                              color: AppColors.deepNavy,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            AppConstants.aiDisclaimerFull,
                            style: AppTextStyles.caption.copyWith(
                              color: AppColors.deepNavy,
                              height: 1.45,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),

              // 5. Simpan ke Riwayat
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Simpan ke Riwayat Pemeriksaan',
                      style: AppTextStyles.bodySemiBold.copyWith(
                        color: AppColors.deepNavy,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppInputField(
                      label: 'Kode / Label Sampel (Opsional)',
                      hint: 'Contoh: SLD-MAL-4032',
                      controller: _codeCtrl,
                      readOnly: _savedRecord != null,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppInputField(
                      label: 'Catatan Tambahan (Opsional)',
                      hint: 'Tulis catatan kondisi sampel atau keterangan singkat',
                      controller: _notesCtrl,
                      maxLines: 2,
                      readOnly: _savedRecord != null,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    AppPrimaryButton(
                      label: _savedRecord != null
                          ? 'Tersimpan di Riwayat'
                          : 'Simpan ke Riwayat',
                      icon: _savedRecord != null
                          ? Icons.check_circle_outline_rounded
                          : Icons.bookmark_add_outlined,
                      loading: _saving,
                      onPressed: _savedRecord != null ? null : _saveToHistory,
                    ),
                    if (widget.isResearcher) ...[
                      const SizedBox(height: AppSpacing.md),
                      AppSecondaryButton(
                        label: 'Tautkan ke Catatan Penelitian',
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
                    ],
                  ],
                ),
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

class _StepBullet extends StatelessWidget {
  final String text;
  const _StepBullet({required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 3),
            child: Icon(
              Icons.check_circle_outline_rounded,
              size: 16,
              color: AppColors.primaryBlue,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              text,
              style: AppTextStyles.body.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
