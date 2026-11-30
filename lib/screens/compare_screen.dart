import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../core/theme/app_theme.dart';
import '../models/segmentation_result.dart';
import '../services/api_service.dart';
import '../services/dummy_store.dart';
import '../shared/components/app_components.dart';

/// Halaman Bandingkan 4 Metode Segmentasi (B0, B1, B2, P1) khusus Peneliti.
class CompareScreen extends StatefulWidget {
  const CompareScreen({super.key});

  @override
  State<CompareScreen> createState() => _CompareScreenState();
}

class _CompareScreenState extends State<CompareScreen> {
  final ImagePicker _picker = ImagePicker();
  ClassifierType _classifier = ClassifierType.svm;
  Uint8List? _imageBytes;
  Map<String, Map<String, dynamic>>? _results;
  bool _isSimulation = false;
  bool _running = false;

  Future<void> _pickImage() async {
    final picked = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 800,
      maxHeight: 800,
    );
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    if (!mounted) return;
    setState(() {
      _imageBytes = bytes;
      _results = null;
    });
  }

  Future<void> _runComparison() async {
    setState(() => _running = true);
    try {
      if (_imageBytes != null) {
        try {
          final res = await ApiService.analyzeAllMethods(
            imageBytes: _imageBytes!,
            classifier: _classifier.code,
          );
          if (!mounted) return;
          setState(() {
            _results = res;
            _isSimulation = false;
            _running = false;
          });
          return;
        } catch (_) {
          // Fallback ke data perbandingan simulasi yang diberi label jelas
        }
      }
      await Future<void>.delayed(const Duration(milliseconds: 550));
      if (!mounted) return;
      setState(() {
        _results = DummyStore.compareDummy(_classifier.code);
        _isSimulation = true;
        _running = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _running = false);
      showAppSnackBar(context, 'Gagal membandingkan: $e', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Bandingkan Metode'),
        leading: IconButton(
          tooltip: 'Kembali',
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 19),
          onPressed: () => Navigator.of(context).pop(),
        ),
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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Evaluasi Paralel B0, B1, B2 vs P1 K-Means',
                      style: AppTextStyles.bodySemiBold.copyWith(
                        color: AppColors.deepNavy,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Pilih citra sel mikroskopis dan model klasifier untuk membandingkan kinerja keempat metode segmentasi.',
                      style: AppTextStyles.caption,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      children: ClassifierType.values.map((c) {
                        final sel = _classifier == c;
                        return Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(
                              right: c == ClassifierType.values.last
                                  ? 0
                                  : AppSpacing.sm,
                            ),
                            child: InkWell(
                              onTap: () => setState(() => _classifier = c),
                              borderRadius: AppRadius.inputRadius,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: sel
                                      ? AppColors.primaryBlue
                                      : AppColors.blueTint,
                                  borderRadius: AppRadius.inputRadius,
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  c.label,
                                  style: AppTextStyles.caption.copyWith(
                                    color: sel
                                        ? AppColors.surface
                                        : AppColors.primaryBlue,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    if (_imageBytes != null) ...[
                      ClipRRect(
                        borderRadius: AppRadius.buttonRadius,
                        child: Image.memory(
                          _imageBytes!,
                          height: 150,
                          width: double.infinity,
                          fit: BoxFit.contain,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ],
                    Row(
                      children: [
                        Expanded(
                          child: AppSecondaryButton(
                            label: _imageBytes == null
                                ? 'Pilih Citra'
                                : 'Ganti Citra',
                            icon: Icons.photo_library_outlined,
                            onPressed: _running ? null : _pickImage,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: AppPrimaryButton(
                            label: 'Bandingkan',
                            loading: _running,
                            height: 48,
                            onPressed: _runComparison,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),

              if (_running)
                const AppLoadingState(
                  title: 'Menjalankan 4 metode segmentasi...',
                )
              else if (_results != null) ...[
                if (_isSimulation) ...[
                  AppCard(
                    color: AppColors.warningTint,
                    borderColor: AppColors.warning.withValues(alpha: 0.4),
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Text(
                      'Data Simulasi: Server backend tidak terhubung atau belum ada citra dipilih.',
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.deepNavy,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
                AppCard(
                  padding: const EdgeInsets.symmetric(
                    vertical: AppSpacing.md,
                    horizontal: AppSpacing.sm,
                  ),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: DataTable(
                      headingTextStyle: AppTextStyles.caption.copyWith(
                        color: AppColors.deepNavy,
                        fontWeight: FontWeight.w700,
                      ),
                      dataTextStyle: AppTextStyles.caption.copyWith(
                        color: AppColors.textPrimary,
                      ),
                      columns: const [
                        DataColumn(label: Text('Metode')),
                        DataColumn(label: Text('Prediksi')),
                        DataColumn(label: Text('Keyakinan')),
                        DataColumn(label: Text('GLCM')),
                        DataColumn(label: Text('Waktu')),
                      ],
                      rows: SegmentationMethod.values.map((m) {
                        final row = _results![m.code] ?? const {};
                        final feat = (row['features'] as Map?) ?? const {};
                        final tex = (feat['texture'] as Map?) ?? const {};
                        final timing = (row['timing'] as Map?) ?? const {};
                        final conf = (row['confidence'] as num?)?.toDouble();
                        final glcm = (tex['glcm_contrast'] as num?)?.toDouble();
                        return DataRow(
                          color: m.isProposed
                              ? WidgetStateProperty.all(AppColors.blueTint)
                              : null,
                          cells: [
                            DataCell(
                              Text(
                                m.shortLabel,
                                style: TextStyle(
                                  fontWeight: m.isProposed
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: m.isProposed
                                      ? AppColors.primaryBlue
                                      : AppColors.deepNavy,
                                ),
                              ),
                            ),
                            DataCell(Text((row['prediction'] ?? '-').toString())),
                            DataCell(
                              Text(
                                conf != null
                                    ? '${conf.toStringAsFixed(1)}%'
                                    : '-',
                              ),
                            ),
                            DataCell(
                              Text(glcm != null ? glcm.toStringAsFixed(2) : '-'),
                            ),
                            DataCell(Text('${timing['total_ms'] ?? '-'} ms')),
                          ],
                        );
                      }).toList(),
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
}
