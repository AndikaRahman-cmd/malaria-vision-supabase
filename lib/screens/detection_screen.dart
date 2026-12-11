import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../core/constants/app_constants.dart';
import '../core/theme/app_theme.dart';
import '../models/segmentation_result.dart';
import '../services/api_service.dart';
import '../services/image_quality_service.dart';
import '../shared/components/app_components.dart';
import '../shared/widgets/app_icons.dart';
import 'detection_result_screen.dart';

class DetectionScreen extends StatefulWidget {
  final VoidCallback? onGoToHistory;
  const DetectionScreen({super.key, this.onGoToHistory});

  @override
  State<DetectionScreen> createState() => _DetectionScreenState();
}

class _DetectionScreenState extends State<DetectionScreen> {
  final ImagePicker _picker = ImagePicker();

  ApiHealthInfo? _healthInfo;
  Uint8List? _selectedBytes;
  String? _selectedFileName;
  ImageQualityReport? _qualityReport;
  SpecimenSample? _selectedPreset;

  bool _analyzing = false;
  String? _analysisError;

  @override
  void initState() {
    super.initState();
    _checkServer();
  }

  Future<void> _checkServer() async {
    final info = await ApiService.fetchHealth();
    if (!mounted) return;
    setState(() => _healthInfo = info);
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 92,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      final report = await ImageQualityService.inspect(bytes);
      if (!mounted) return;
      setState(() {
        _selectedBytes = bytes;
        _selectedFileName = picked.name;
        _qualityReport = report;
        _selectedPreset = null;
        _analysisError = null;
      });
    } catch (e) {
      if (mounted) {
        showAppSnackBar(
          context,
          'Gagal membuka ${source == ImageSource.camera ? 'kamera' : 'galeri'}: $e',
          isError: true,
        );
      }
    }
  }

  void _selectPresetSample(SpecimenSample sample) {
    setState(() {
      _selectedPreset = sample;
      _selectedBytes = null;
      _selectedFileName = '${sample.id} (Sampel Simulasi)';
      _analysisError = null;
      _qualityReport = const ImageQualityReport(
        width: 256,
        height: 256,
        sizeBytes: 48200,
        formatLabel: 'SIMULASI',
        isResolutionAdequate: true,
        isFileSizeAcceptable: true,
        notes: [
          'Sampel referensi preset untuk evaluasi pipeline secara simulasi.',
          'Hasil akan ditandai secara eksplisit sebagai Mode Simulasi.',
        ],
      );
    });
  }

  void _clearSelection() {
    setState(() {
      _selectedBytes = null;
      _selectedFileName = null;
      _qualityReport = null;
      _selectedPreset = null;
      _analysisError = null;
    });
  }

  Future<void> _confirmAndAnalyze() async {
    if (_selectedBytes == null && _selectedPreset == null) return;
    setState(() {
      _analyzing = true;
      _analysisError = null;
    });

    try {
      SegmentationAnalysisResult result;
      Uint8List? maskBytes;
      bool usedSimulationFallback = false;

      if (_selectedBytes != null) {
        try {
          final json = await ApiService.predict(
            imageBytes: _selectedBytes!,
            filename: _selectedFileName ?? 'sample.png',
            includeVisual: true,
          );
          maskBytes = ApiService.decodeBase64Image(
            json['mask_base64'] as String?,
          );
          result = SegmentationAnalysisResult.fromBackend(
            json,
            method: SegmentationMethod.p1,
            classifier: ClassifierType.svm,
          );
        } on ApiServerException catch (e) {
          if (!mounted) return;
          setState(() {
            _analyzing = false;
            _analysisError = e.message;
          });
          return;
        } catch (_) {
          // Server FastAPI belum terjangkau -> fallback simulasi berlabel jelas
          await Future<void>.delayed(const Duration(milliseconds: 800));
          usedSimulationFallback = true;
          final idx = _selectedBytes!.length % 2 == 0 ? 0 : 2;
          result = MockAnalysisRepository.evaluate(
            specimen: MockAnalysisRepository.presetSamples[idx],
            method: SegmentationMethod.p1,
            classifier: ClassifierType.svm,
          );
        }
      } else {
        await Future<void>.delayed(const Duration(milliseconds: 700));
        usedSimulationFallback = true;
        result = MockAnalysisRepository.evaluate(
          specimen: _selectedPreset!,
          method: SegmentationMethod.p1,
          classifier: ClassifierType.svm,
        );
      }

      if (!mounted) return;
      setState(() => _analyzing = false);

      final goHistory = await Navigator.of(context).push<bool>(
        MaterialPageRoute<bool>(
          builder: (_) => DetectionResultScreen(
            analysis: result,
            imageBytes: _selectedBytes,
            maskBytes: maskBytes,
            qualityReport: _qualityReport,
            fileName: _selectedFileName,
            isSimulation: usedSimulationFallback || !result.isReal,
            analyzedAt: DateTime.now(),
          ),
        ),
      );
      if (goHistory == true && mounted) {
        widget.onGoToHistory?.call();
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _analyzing = false;
        _analysisError =
            'Gagal memproses citra: ${e.toString().replaceFirst('Exception: ', '')}';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasSelection = _selectedBytes != null || _selectedPreset != null;
    final online = _healthInfo?.online ?? false;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Deteksi Malaria'),
        actions: [
          IconButton(
            tooltip: 'Pengaturan Server Backend AI',
            icon: Icon(
              Icons.dns_outlined,
              color: online ? AppColors.success : AppColors.textSecondary,
            ),
            onPressed: () =>
                showServerUrlDialog(context, onSaved: _checkServer),
          ),
        ],
      ),
      body: SafeArea(
        child: _analyzing
            ? _buildProcessingView()
            : SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.pageHorizontal,
                  AppSpacing.sm,
                  AppSpacing.pageHorizontal,
                  AppSpacing.xxxl,
                ),
                child: hasSelection
                    ? _buildPreviewConfirmView()
                    : _buildUploadPickerView(),
              ),
      ),
    );
  }

  /// Layar Image Processing sesuai DESIGN.md 9.6:
  /// Menampilkan pratinjau citra terpilih + indikator tanpa progress persen palsu.
  Widget _buildProcessingView() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.pageHorizontal),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: AppSpacing.lg),
          AppCard(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: ClipRRect(
              borderRadius: AppRadius.buttonRadius,
              child: Container(
                height: 220,
                color: AppColors.deepNavy,
                alignment: Alignment.center,
                child: _selectedBytes != null
                    ? Image.memory(_selectedBytes!, fit: BoxFit.contain)
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const LucideIcon(
                            LucideGlyph.microscope,
                            size: 44,
                            color: AppColors.softBlue,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            _selectedPreset?.name ?? 'Citra Terpilih',
                            style: AppTextStyles.bodySemiBold.copyWith(
                              color: AppColors.surface,
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          AppCard(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.xl,
              vertical: AppSpacing.xxl,
            ),
            child: Column(
              children: [
                const SizedBox(
                  width: 34,
                  height: 34,
                  child: CircularProgressIndicator(
                    strokeWidth: 3,
                    color: AppColors.primaryBlue,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  'Menganalisis Citra Mikroskopis...',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.h4.copyWith(color: AppColors.deepNavy),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Menjalankan pipeline segmentasi P1 K-Means dan klasifier SVM. Mohon tunggu sebentar.',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.body.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUploadPickerView() {
    final online = _healthInfo?.online ?? false;
    final statusLabel =
        _healthInfo?.summaryLabel ?? 'Memeriksa koneksi server...';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xl,
            vertical: AppSpacing.xxl,
          ),
          decoration: BoxDecoration(
            color: AppColors.blueTint,
            borderRadius: AppRadius.largeCardRadius,
            border: Border.all(color: AppColors.softBlue, width: 1.2),
          ),
          child: Column(
            children: [
              Container(
                width: 68,
                height: 68,
                decoration: const BoxDecoration(
                  color: AppColors.surface,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: const LucideIcon(
                  LucideGlyph.uploadCloud,
                  size: 32,
                  color: AppColors.primaryBlue,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                'Unggah Citra Sel Darah Mikroskopis',
                textAlign: TextAlign.center,
                style: AppTextStyles.h3.copyWith(color: AppColors.deepNavy),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Pilih citra apusan darah tipis dari galeri atau kamera. Tinjau kualitas citra terlebih dahulu sebelum mengonfirmasi analisis.',
                textAlign: TextAlign.center,
                style: AppTextStyles.body.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              AppStatusBadge(
                label: statusLabel,
                color: online ? AppColors.success : AppColors.info,
                backgroundColor: online
                    ? AppColors.successTint
                    : AppColors.surface,
                icon: online
                    ? Icons.cloud_done_outlined
                    : Icons.science_outlined,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xl),

        AppPrimaryButton(
          label: 'Unggah dari Galeri',
          icon: Icons.photo_library_outlined,
          onPressed: () => _pickImage(ImageSource.gallery),
        ),
        const SizedBox(height: AppSpacing.md),
        AppSecondaryButton(
          label: 'Ambil dari Kamera',
          icon: Icons.camera_alt_outlined,
          onPressed: () => _pickImage(ImageSource.camera),
        ),

        const SizedBox(height: AppSpacing.sectionGap),

        AppCard(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const LucideIcon(
                    LucideGlyph.microscope,
                    size: 18,
                    color: AppColors.primaryBlue,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      'Sampel Referensi (Simulasi)',
                      style: AppTextStyles.bodySemiBold.copyWith(
                        color: AppColors.deepNavy,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Gunakan sampel preset untuk menguji alur konfirmasi dan inspeksi teknis tanpa berkas mikroskop.',
                style: AppTextStyles.caption,
              ),
              const SizedBox(height: AppSpacing.md),
              ...MockAnalysisRepository.presetSamples.map(
                (sample) => Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: InkWell(
                    onTap: () => _selectPresetSample(sample),
                    borderRadius: AppRadius.buttonRadius,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.md - 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: AppRadius.buttonRadius,
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  sample.name,
                                  style: AppTextStyles.label.copyWith(
                                    color: AppColors.deepNavy,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  '${sample.id} • ${sample.stage}',
                                  style: AppTextStyles.small,
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.chevron_right_rounded,
                            size: 18,
                            color: AppColors.textMuted,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          AppConstants.aiDisclaimerShort,
          textAlign: TextAlign.center,
          style: AppTextStyles.small.copyWith(color: AppColors.textSecondary),
        ),
      ],
    );
  }

  Widget _buildPreviewConfirmView() {
    final q = _qualityReport;
    final online = _healthInfo?.online ?? false;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_analysisError != null) ...[
          AppCard(
            color: AppColors.dangerTint,
            borderColor: AppColors.danger.withValues(alpha: 0.4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Analisis Gagal',
                  style: AppTextStyles.bodySemiBold.copyWith(
                    color: AppColors.danger,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _analysisError!,
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.deepNavy,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
        ],

        // 1. Pratinjau Citra + Aksi Ganti & Hapus (DESIGN.md 9.5)
        AppCard(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Pratinjau Citra Terpilih',
                      style: AppTextStyles.bodySemiBold.copyWith(
                        color: AppColors.deepNavy,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => _pickImage(ImageSource.gallery),
                    child: const Text('Ganti'),
                  ),
                  TextButton(
                    onPressed: _clearSelection,
                    child: Text(
                      'Hapus',
                      style: AppTextStyles.label.copyWith(
                        color: AppColors.danger,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              ClipRRect(
                borderRadius: AppRadius.buttonRadius,
                child: Container(
                  height: 235,
                  color: AppColors.deepNavy,
                  alignment: Alignment.center,
                  child: _selectedBytes != null
                      ? Image.memory(
                          _selectedBytes!,
                          width: double.infinity,
                          height: 235,
                          fit: BoxFit.contain,
                        )
                      : Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const LucideIcon(
                              LucideGlyph.microscope,
                              size: 46,
                              color: AppColors.softBlue,
                            ),
                            const SizedBox(height: AppSpacing.md),
                            Text(
                              _selectedPreset?.name ?? 'Sampel Simulasi',
                              style: AppTextStyles.bodySemiBold.copyWith(
                                color: AppColors.surface,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _selectedPreset?.stainDescription ?? '',
                              style: AppTextStyles.small.copyWith(
                                color: AppColors.softBlue,
                              ),
                            ),
                          ],
                        ),
                ),
              ),
              if (_selectedFileName != null) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Berkas: $_selectedFileName',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.small,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),

        // 2. Pemeriksaan Kualitas Citra
        if (q != null)
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Kualitas Citra',
                        style: AppTextStyles.bodySemiBold.copyWith(
                          color: AppColors.deepNavy,
                        ),
                      ),
                    ),
                    q.isReady
                        ? const AppStatusBadge(
                            label: 'Siap Dianalisis',
                            color: AppColors.success,
                            backgroundColor: AppColors.successTint,
                            icon: Icons.check_circle_outline_rounded,
                          )
                        : AppStatusBadge.warning('Perlu Perhatian'),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Expanded(
                      child: _QualityChip(
                        label: 'Resolusi',
                        value: q.resolutionText,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: _QualityChip(label: 'Ukuran', value: q.sizeText),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: _QualityChip(
                        label: 'Format',
                        value: q.formatLabel,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                ...q.notes.map(
                  (note) => Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          q.isReady
                              ? Icons.check_rounded
                              : Icons.warning_amber_rounded,
                          size: 16,
                          color: q.isReady
                              ? AppColors.success
                              : AppColors.warning,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(note, style: AppTextStyles.caption),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: AppSpacing.lg),

        // 3. Info Pipeline AI Aktif (P1 K-Means + SVM)
        AppCard(
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.blueTint,
                  borderRadius: AppRadius.inputRadius,
                ),
                alignment: Alignment.center,
                child: const LucideIcon(
                  LucideGlyph.microscope,
                  size: 20,
                  color: AppColors.primaryBlue,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Pipeline P1 K-Means + SVM',
                      style: AppTextStyles.bodySemiBold.copyWith(
                        color: AppColors.deepNavy,
                      ),
                    ),
                    Text(
                      _healthInfo?.summaryLabel ?? 'Mode Simulasi',
                      style: AppTextStyles.small,
                    ),
                  ],
                ),
              ),
              AppStatusBadge(
                label: online ? 'Online' : 'Simulasi',
                color: online ? AppColors.success : AppColors.info,
                backgroundColor: online
                    ? AppColors.successTint
                    : AppColors.infoTint,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xl),

        AppPrimaryButton(
          label: 'Konfirmasi & Mulai Analisis',
          icon: Icons.play_arrow_rounded,
          onPressed: (q?.isReady ?? true) ? _confirmAndAnalyze : null,
        ),
      ],
    );
  }
}

class _QualityChip extends StatelessWidget {
  final String label;
  final String value;
  const _QualityChip({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.blueTint,
        borderRadius: AppRadius.inputRadius,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppTextStyles.small),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.caption.copyWith(
              color: AppColors.deepNavy,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
