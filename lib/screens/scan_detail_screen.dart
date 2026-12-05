import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/constants/app_constants.dart';
import '../core/theme/app_theme.dart';
import '../models/scan_record.dart';
import '../services/scan_service.dart';
import '../shared/components/app_components.dart';
import 'research_note_form_screen.dart';

/// Halaman Detail Riwayat Deteksi (DESIGN.md 9.7, 9.8, 10).
/// Hasil prediksi & skor keyakinan bersifat read-only agar tidak dimanipulasi manual.
class ScanDetailScreen extends StatefulWidget {
  final ScanRecord record;
  final bool isResearcher;

  const ScanDetailScreen({
    super.key,
    required this.record,
    required this.isResearcher,
  });

  @override
  State<ScanDetailScreen> createState() => _ScanDetailScreenState();
}

class _ScanDetailScreenState extends State<ScanDetailScreen> {
  late ScanRecord _r;
  bool _showMask = false;

  @override
  void initState() {
    super.initState();
    _r = widget.record;
  }

  Future<void> _editNotes() async {
    final codeCtrl = TextEditingController(text: _r.sampleCode ?? '');
    final notesCtrl = TextEditingController(text: _r.notes ?? '');

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Ubah Catatan Sampel', style: AppTextStyles.h4),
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
                labelText: 'Catatan',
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
        'Catatan sampel berhasil diperbarui.',
        isSuccess: true,
      );
    } catch (e) {
      if (mounted) {
        showAppSnackBar(context, 'Gagal memperbarui catatan: $e', isError: true);
      }
    }
  }

  Future<void> _deleteRecord() async {
    final ok = await showAppConfirmationDialog(
      context,
      title: 'Hapus Riwayat Ini?',
      message:
          'Riwayat pemeriksaan ini akan dihapus permanen dan tidak dapat dikembalikan.',
      confirmLabel: 'Hapus',
      isDestructive: true,
    );
    if (!ok) return;
    try {
      await ScanService.delete(_r);
      if (!mounted) return;
      showAppSnackBar(context, 'Riwayat berhasil dihapus.', isSuccess: true);
      Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        showAppSnackBar(context, 'Gagal menghapus riwayat: $e', isError: true);
      }
    }
  }

  Future<void> _exportJson() async {
    final data = {
      'id': _r.id,
      'sample_code': _r.sampleCode,
      'prediction': _r.prediction,
      'confidence': _r.confidence,
      'method': _r.method,
      'classifier': _r.classifier,
      'is_production_model': _r.isProductionModel,
      'mask_status': _r.maskStatus,
      'notes': _r.notes,
      'features': _r.features,
      'timing': _r.timing,
      'created_at': _r.createdAt.toIso8601String(),
    };
    await Clipboard.setData(
      ClipboardData(text: const JsonEncoder.withIndent('  ').convert(data)),
    );
    if (mounted) {
      showAppSnackBar(
        context,
        'Data detail hasil (JSON) disalin ke papan klip.',
        isSuccess: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasMask = _r.maskBytes != null || (_r.maskUrl?.isNotEmpty ?? false);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Detail Pemeriksaan'),
        leading: IconButton(
          tooltip: 'Kembali',
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 19),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          IconButton(
            tooltip: 'Ubah catatan',
            icon: const Icon(Icons.edit_note_outlined, size: 22),
            onPressed: _editNotes,
          ),
          if (widget.isResearcher)
            IconButton(
              tooltip: 'Ekspor JSON',
              icon: const Icon(Icons.ios_share_rounded, size: 20),
              onPressed: _exportJson,
            ),
          IconButton(
            tooltip: 'Hapus riwayat',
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
              // Gambar asli vs Mask AI (berlabel jelas sesuai DESIGN.md 14)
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
                        if (widget.isResearcher && hasMask)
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

              // Ringkasan Prediksi
              AppCard(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _r.isParasitized
                        ? AppStatusBadge.parasitized(
                            technical: widget.isResearcher,
                          )
                        : AppStatusBadge.uninfected(
                            technical: widget.isResearcher,
                          ),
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
                                'Tingkat Keyakinan Model',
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
                          Text(
                            'Bukan probabilitas diagnosis medis. Konfirmasi selalu melalui tenaga kesehatan.',
                            style: AppTextStyles.small,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _KeyValueRow(
                      label: 'Model / Metode',
                      value:
                          '${_r.method.toUpperCase()} • ${_r.classifier.toUpperCase()}',
                    ),
                    const SizedBox(height: 6),
                    _KeyValueRow(
                      label: 'Status Model',
                      value: _r.isProductionModel
                          ? 'Model Produksi (P1 + SVM)'
                          : 'Simulasi / Heuristik',
                    ),
                    if (_r.notes != null && _r.notes!.isNotEmpty) ...[
                      const Divider(height: 24, color: AppColors.border),
                      Text(
                        'Catatan',
                        style: AppTextStyles.caption.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(_r.notes!, style: AppTextStyles.body),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),

              // Konten spesifik peran
              if (!widget.isResearcher) ...[
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Anjuran Tindak Lanjut',
                        style: AppTextStyles.bodySemiBold.copyWith(
                          color: AppColors.deepNavy,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        AppConstants.aiDisclaimerFull,
                        style: AppTextStyles.body.copyWith(
                          color: AppColors.textSecondary,
                          height: 1.55,
                        ),
                      ),
                    ],
                  ),
                ),
              ] else ...[
                if (_r.features.isNotEmpty) ...[
                  _buildFeaturesCard(),
                  const SizedBox(height: AppSpacing.lg),
                ],
                AppSecondaryButton(
                  label: 'Buat Catatan Riset dari Hasil Ini',
                  icon: Icons.note_add_outlined,
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => ResearchNoteFormScreen(
                        initialScanId: _r.id,
                        initialSampleCode: _r.sampleCode,
                      ),
                    ),
                  ),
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
            ],
          ),
        ),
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
            'Parameter Teknis Hasil Ekstraksi',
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
                      child: _KeyValueRow(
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
            _KeyValueRow(
              label: 'Total Latensi',
              value: '${_r.timing['total_ms'] ?? '-'} ms',
            ),
          ],
        ],
      ),
    );
  }
}

class _KeyValueRow extends StatelessWidget {
  final String label;
  final String value;
  const _KeyValueRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(label, style: AppTextStyles.caption)),
        Text(
          value,
          style: AppTextStyles.caption.copyWith(
            color: AppColors.deepNavy,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
