import 'package:flutter/material.dart';

import '../core/konstanta.dart';
import '../core/tema/tema.dart';
import '../models/riwayat_scan.dart';
import '../models/hasil_analisis.dart';
import '../services/preferensi.dart';
import '../services/ekspor_csv.dart';
import '../services/riwayat_service.dart';
import '../widgets/komponen.dart';
import '../widgets/widget_riset.dart';


class ScanDetailScreen extends StatefulWidget {
  final ScanRecord record;
  final String? heroTag;

  const ScanDetailScreen({super.key, required this.record, this.heroTag});

  @override
  State<ScanDetailScreen> createState() => _ScanDetailScreenState();
}

class _ScanDetailScreenState extends State<ScanDetailScreen> {
  late ScanRecord _r;
  bool _showMask = false;
  bool _updatingGroundTruth = false;

  @override
  void initState() {
    super.initState();
    _r = widget.record;
  }

  // [CRUD - UPDATE] Ubah kode sampel & catatan peneliti via ScanService.updateNotes()
  Future<void> _editNotes() async {
    final codeCtrl = TextEditingController(text: _r.sampleCode ?? '');
    final notesCtrl = TextEditingController(text: _r.notes ?? '');

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Ubah Catatan Peneliti', style: AppTextStyles.h4),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: codeCtrl,
              decoration: const InputDecoration(
                labelText: 'Kode Sampel',
                hintText: 'Contoh: SLD-MAL-4029',
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: notesCtrl,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Catatan & Pengamatan',
                hintText: 'Tambahkan catatan pengamatan...',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(minimumSize: const Size(0, 42)),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );

    if (saved != true) return;
    try {
      await ScanService.updateNotes(
        _r.id,
        sampleCode: codeCtrl.text,
        notes: notesCtrl.text,
      );
      if (!mounted) return;
      setState(() {
        _r.sampleCode = codeCtrl.text.trim().isEmpty
            ? null
            : codeCtrl.text.trim();
        _r.notes = notesCtrl.text.trim().isEmpty ? null : notesCtrl.text.trim();
      });
      showAppSnackBar(
        context,
        'Catatan peneliti berhasil diperbarui.',
        isSuccess: true,
      );
    } catch (e) {
      if (mounted) {
        showAppSnackBar(context, 'Gagal memperbarui catatan: $e', isError: true);
      }
    }
  }

  // [CRUD - DELETE] Hapus rekaman ini secara permanen via ScanService.delete()
  Future<void> _deleteRecord() async {
    final ok = await showAppConfirmationDialog(
      context,
      title: 'Hapus Rekaman Ini?',
      message:
          'Rekaman analisis ini akan dihapus permanen sesuai kebijakan retensi data.',
      confirmLabel: 'Hapus',
      isDestructive: true,
    );
    if (!ok) return;
    try {
      await ScanService.delete(_r);
      if (!mounted) return;
      showAppSnackBar(context, 'Rekaman berhasil dihapus.', isSuccess: true);
      Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        showAppSnackBar(context, 'Gagal menghapus rekaman: $e', isError: true);
      }
    }
  }

  // [CRUD - UPDATE] Ubah Label Aktual (Ground Truth) via ScanService.updateGroundTruth()
  Future<void> _setGroundTruth(String? value) async {
    if (_updatingGroundTruth || _r.groundTruth == value) return;
    setState(() => _updatingGroundTruth = true);
    try {
      await ScanService.updateGroundTruth(_r, groundTruth: value);
      if (!mounted) return;
      setState(() {});
      showAppSnackBar(
        context,
        value == null
            ? 'Label aktual (Ground Truth) dihapus.'
            : 'Label aktual diperbarui ke $value.',
        isSuccess: true,
      );
    } catch (e) {
      if (mounted) {
        showAppSnackBar(
          context,
          'Gagal memperbarui label aktual: $e',
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => _updatingGroundTruth = false);
    }
  }

  Future<void> _exportReport() async {
    final anonymize = await AppPreferences.isAnonymizeExportEnabled();
    final sampleCode = (_r.sampleCode != null && _r.sampleCode!.trim().isNotEmpty)
        ? _r.sampleCode!.trim()
        : 'Sampel_${_r.id.substring(0, _r.id.length > 6 ? 6 : _r.id.length)}';
    final baseName =
        'CytoMal_${anonymize ? 'ANON' : sampleCode}_${ReportExportService.fileTimestamp(_r.createdAt)}';

    if (!mounted) return;
    await ReportExportService.showCsvExportSheet(
      context,
      records: [_r],
      baseFileName: baseName,
      anonymized: anonymize,
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasMask = _r.maskBytes != null || (_r.maskUrl?.isNotEmpty ?? false);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Detail Rekaman Riset'),
        leading: IconButton(
          tooltip: 'Kembali',
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 19),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          IconButton(
            tooltip: 'Ubah catatan peneliti',
            icon: const Icon(Icons.edit_note_outlined, size: 22),
            onPressed: _editNotes,
          ),
          IconButton(
            tooltip: 'Ekspor laporan (CSV)',
            icon: const Icon(Icons.download_outlined, size: 21),
            onPressed: _exportReport,
          ),
          IconButton(
            tooltip: 'Hapus rekaman',
            icon: const Icon(
              Icons.delete_outline_rounded,
              size: 21,
              color: AppColors.danger,
            ),
            onPressed: _deleteRecord,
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
         
              AppCard(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          _showMask ? 'Visualisasi Mask AI' : 'Citra Asli',
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.deepNavy,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (hasMask)
                          TextButton(
                            onPressed: () =>
                                setState(() => _showMask = !_showMask),
                            child: Text(
                              _showMask ? 'Lihat Citra Asli' : 'Lihat Mask AI',
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    if (widget.heroTag != null)
                      Hero(
                        tag: widget.heroTag!,
                        child: RecordImage(
                          bytes: _showMask ? _r.maskBytes : _r.imageBytes,
                          url: _showMask ? _r.maskUrl : _r.imageUrl,
                          isParasitized: _r.isParasitized,
                          width: double.infinity,
                          height: 210,
                          fit: BoxFit.contain,
                        ),
                      )
                    else
                      RecordImage(
                        bytes: _showMask ? _r.maskBytes : _r.imageBytes,
                        url: _showMask ? _r.maskUrl : _r.imageUrl,
                        isParasitized: _r.isParasitized,
                        width: double.infinity,
                        height: 210,
                        fit: BoxFit.contain,
                      ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),

           
              AppCard(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _r.isParasitized
                        ? AppStatusBadge.parasitized(technical: true)
                        : AppStatusBadge.uninfected(technical: true),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      _r.sampleCode ?? 'Sampel Pemeriksaan',
                      style: AppTextStyles.h3.copyWith(
                        color: AppColors.deepNavy,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      formatDateTime(_r.createdAt),
                      style: AppTextStyles.caption,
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
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                '${_r.confidence.toStringAsFixed(1)}%',
                                style: AppTextStyles.h4.copyWith(
                                  color: AppColors.primaryBlue,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          if (_r.decisionScore != null) ...[
                            Text(
                              'Margin Linear SVM: ${_r.decisionScore! >= 0 ? '+' : ''}${_r.decisionScore!.toStringAsFixed(4)}'
                              '${_r.confidenceLevel != null ? ' • Kategori: ${_r.confidenceLevel}' : ''}',
                              style: AppTextStyles.caption.copyWith(
                                color: AppColors.deepNavy,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 4),
                          ],
                          Text(
                            'Skor keyakinan model bukan probabilitas infeksi dan tidak menggantikan diagnosis medis.',
                            style: AppTextStyles.small,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    KeyValueRow(
                      label: 'Versi Model / Metode',
                      value:
                          '${_r.method.toUpperCase()} • ${_r.classifier.toUpperCase()}',
                    ),
                    const SizedBox(height: 6),
                    KeyValueRow(
                      label: 'Status Model',
                      value: _r.isProductionModel
                          ? 'Model Produksi (P1 + SVM)'
                          : 'Simulasi / Heuristik',
                    ),
                    const Divider(height: 24, color: AppColors.border),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Label Aktual (Ground Truth)',
                          style: AppTextStyles.caption.copyWith(
                            fontWeight: FontWeight.w700,
                            color: AppColors.deepNavy,
                          ),
                        ),
                        if (_r.groundTruth != null)
                          AppStatusBadge(
                            label: _r.groundTruth!.toLowerCase() ==
                                    _r.prediction.toLowerCase()
                                ? '✓ Sesuai Prediksi'
                                : '✗ Berbeda',
                            color: _r.groundTruth!.toLowerCase() ==
                                    _r.prediction.toLowerCase()
                                ? AppColors.success
                                : AppColors.warning,
                            backgroundColor: _r.groundTruth!.toLowerCase() ==
                                    _r.prediction.toLowerCase()
                                ? AppColors.successTint
                                : AppColors.warningTint,
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Verifikasi label mikroskopis aktual untuk memperbarui Confusion Matrix di Beranda.',
                      style: AppTextStyles.small,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    GroundTruthSelector(
                      value: _r.groundTruth,
                      enabled: !_updatingGroundTruth,
                      onChanged: _setGroundTruth,
                    ),
                    const Divider(height: 24, color: AppColors.border),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Catatan Peneliti',
                          style: AppTextStyles.caption.copyWith(
                            fontWeight: FontWeight.w700,
                            color: AppColors.deepNavy,
                          ),
                        ),
                        TextButton(
                          onPressed: _editNotes,
                          child: const Text('Ubah Catatan'),
                        ),
                      ],
                    ),
                    Text(
                      (_r.notes != null && _r.notes!.isNotEmpty)
                          ? _r.notes!
                          : 'Belum ada catatan penelitian untuk sampel ini.',
                      style: AppTextStyles.body.copyWith(
                        color: (_r.notes != null && _r.notes!.isNotEmpty)
                            ? AppColors.textPrimary
                            : AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),

              if (_r.xaiTopFeatures.isNotEmpty) ...[
                _buildXaiCard(_r.xaiTopFeatures),
                const SizedBox(height: AppSpacing.lg),
              ],

              if (_r.features.isNotEmpty) ...[
                _buildFeaturesCard(),
                const SizedBox(height: AppSpacing.lg),
              ],

              AppOutlinedButton(
                label: 'Ekspor Laporan (CSV)',
                icon: Icons.download_outlined,
                onPressed: _exportReport,
              ),
              const SizedBox(height: AppSpacing.lg),

              AppCard(
                color: AppColors.infoTint,
                borderColor: AppColors.softBlue.withValues(alpha: 0.45),
                child: Text(
                  AppConstants.aiDisclaimerShort,
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.deepNavy,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildXaiCard(List<SvmFeatureContribution> items) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Top-${items.length} Kontribusi Fitur Linear SVM (w × z)',
            style: AppTextStyles.bodySemiBold.copyWith(
              color: AppColors.deepNavy,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Kontribusi positif (+) mendorong Parasitized, negatif (-) mendorong Uninfected.',
            style: AppTextStyles.small,
          ),
          const SizedBox(height: AppSpacing.md),
          SvmXaiContributionList(items: items, trackColor: AppColors.border),
        ],
      ),
    );
  }

  Widget _buildFeaturesCard() {
    final groups = <String, String>{
      'shape': 'Fitur Bentuk (Shape)',
      'color': 'Fitur Warna (CIE Lab)',
      'texture': 'Fitur Tekstur (GLCM & LBP)',
    };
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Informasi Teknis Ekstraksi Fitur',
            style: AppTextStyles.bodySemiBold.copyWith(
              color: AppColors.deepNavy,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          ...groups.entries.map((entry) {
            final raw = _r.features[entry.key];
            if (raw is! Map || raw.isEmpty) return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.value,
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.primaryBlue,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  ...raw.entries.map(
                    (kv) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: KeyValueRow(
                        label: kv.key.toString(),
                        value: kv.value is num
                            ? (kv.value as num).toStringAsFixed(3)
                            : kv.value.toString(),
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
          if (_r.timing.isNotEmpty) ...[
            const Divider(color: AppColors.border),
            const SizedBox(height: 6),
            KeyValueRow(
              label: 'Total Latensi',
              value: '${_r.timing['total_ms'] ?? '-'} ms',
            ),
          ],
        ],
      ),
    );
  }
}
