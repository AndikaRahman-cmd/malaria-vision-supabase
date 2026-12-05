import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../core/constants/app_constants.dart';
import '../core/theme/app_theme.dart';
import '../models/scan_record.dart';
import '../models/segmentation_result.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';
import '../services/image_quality_service.dart';
import '../shared/components/app_components.dart';
import '../shared/widgets/app_icons.dart';
import 'detection_result_screen.dart';

/// Halaman Deteksi / Unggah Citra Mikroskopis (DESIGN.md 9.6).
/// Menggunakan model terbaik tunggal: P1 (K-Means CIE L*a*b* + Morfologi) + SVM Linear.
class DetectionScreen extends StatefulWidget {
  const DetectionScreen({super.key});

  @override
  State<DetectionScreen> createState() => _DetectionScreenState();
}

class _DetectionScreenState extends State<DetectionScreen> {
  UserProfile? _profile;
  ApiHealthInfo? _healthInfo;

  // State unggahan yang belum dikonfirmasi
  Uint8List? _selectedBytes;
  String? _selectedFileName;
  ImageQualityReport? _qualityReport;
  SpecimenSample? _selectedPreset; // Opsional untuk pengujian simulasi

  bool _analyzing = false;

  bool get _serverOnline => _healthInfo?.online ?? false;

  @override
  void initState() {
    super.initState();
    _loadContext();
    AuthService.profileRevision.addListener(_loadContext);
  }

  @override
  void dispose() {
    AuthService.profileRevision.removeListener(_loadContext);
    super.dispose();
  }

  Future<void> _loadContext() async {
    final p = await AuthService.fetchProfile();
    final health = await ApiService.fetchHealth();
    if (!mounted) return;
    setState(() {
      _profile = p;
      _healthInfo = health;
    });
  }

  Future<void> _uploadImage() async {
    try {
      final picked = await FilePicker.pickFile(
        dialogTitle: 'Upload Citra Sampel Darah (PNG/JPG)',
        type: FileType.custom,
        allowedExtensions: const ['png', 'jpg', 'jpeg', 'webp'],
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
      });
    } catch (e) {
      if (mounted) {
        showAppSnackBar(
          context,
          'Gagal mengunggah gambar: $e',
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
      _qualityReport = const ImageQualityReport(
        width: 256,
        height: 256,
        sizeBytes: 48200,
        formatLabel: 'SIMULASI',
        isResolutionAdequate: true,
        isFileSizeAcceptable: true,
        notes: [
          'Sampel contoh preset untuk simulasi alur analisis tanpa berkas unggahan.',
          'Hasil yang ditampilkan akan diberi label Simulasi secara eksplisit.',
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
    });
  }

  Future<void> _confirmAndAnalyze() async {
    if (_selectedBytes == null && _selectedPreset == null) return;
    setState(() => _analyzing = true);

    final isResearcher = _profile?.isResearcher ?? false;

    try {
      SegmentationAnalysisResult result;
      Uint8List? maskBytes;
      Uint8List? contourOverlayBytes;
      bool usedSimulationFallback = false;

      if (_selectedBytes != null) {
        try {
          final json = await ApiService.predict(
            imageBytes: _selectedBytes!,
            filename: _selectedFileName ?? 'sample.png',
            includeVisual: true,
          );
          final visuals = Map<String, dynamic>.from(
            (json['visuals'] as Map?) ?? const {},
          );
          maskBytes = ApiService.decodeBase64Image(
            (visuals['mask_p1_png'] as String?) ??
                (json['mask_base64'] as String?),
          );
          contourOverlayBytes = ApiService.decodeBase64Image(
            visuals['contour_overlay_png'] as String?,
          );
          result = SegmentationAnalysisResult.fromBackend(
            json,
            method: SegmentationMethod.p1,
            classifier: ClassifierType.svm,
          );
        } on ApiServerException catch (e) {
          // Server aktif namun menolak berkas/permintaan (mis. bukan PNG/JPG valid).
          if (!mounted) return;
          setState(() => _analyzing = false);
          showAppSnackBar(
            context,
            'Server API menolak citra: ${e.message}',
            isError: true,
          );
          return;
        } catch (_) {
          // Server belum terjangkau -> fallback simulasi yang jujur & berlabel jelas
          final baseUrl = await ApiService.getBaseUrl();
          await Future<void>.delayed(const Duration(milliseconds: 650));
          usedSimulationFallback = true;
          final idx = _selectedBytes!.length % 2 == 0 ? 0 : 2;
          result = MockAnalysisRepository.evaluate(
            specimen: MockAnalysisRepository.presetSamples[idx],
            method: SegmentationMethod.p1,
            classifier: ClassifierType.svm,
          );
          if (mounted) {
            showAppSnackBar(
              context,
              'Server API tidak terjangkau ($baseUrl). Menampilkan hasil simulasi.',
            );
          }
        }
      } else {
        await Future<void>.delayed(const Duration(milliseconds: 650));
        usedSimulationFallback = true;
        result = MockAnalysisRepository.evaluate(
          specimen: _selectedPreset!,
          method: SegmentationMethod.p1,
          classifier: ClassifierType.svm,
        );
      }

      if (!mounted) return;
      setState(() => _analyzing = false);

      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => DetectionResultScreen(
            analysis: result,
            imageBytes: _selectedBytes,
            maskBytes: maskBytes,
            contourOverlayBytes: contourOverlayBytes,
            isResearcher: isResearcher,
            isSimulation: usedSimulationFallback || !result.isReal,
            analyzedAt: DateTime.now(),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _analyzing = false);
      showAppSnackBar(
        context,
        'Analisis gagal dijalankan: $e',
        isError: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isResearcher = _profile?.isResearcher ?? false;
    final hasSelection = _selectedBytes != null || _selectedPreset != null;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Deteksi Malaria AI'),
        actions: [
          IconButton(
            tooltip: 'Pengaturan Server API P1 + SVM',
            icon: Icon(
              Icons.dns_outlined,
              color: _serverOnline
                  ? AppColors.success
                  : AppColors.textSecondary,
            ),
            onPressed: () =>
                showServerUrlDialog(context, onSaved: _loadContext),
          ),
        ],
      ),
      body: SafeArea(
        child: _analyzing
            ? const AppLoadingState(
                title: 'Sedang menganalisis citra mikroskopis...',
                subtitle:
                    'Menjalankan pipeline P1 (K-Means CIE Lab + Morfologi) dan klasifikasi SVM.',
              )
            : SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.pageHorizontal,
                  AppSpacing.sm,
                  AppSpacing.pageHorizontal,
                  AppSpacing.xxxl,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (!hasSelection)
                      _buildUploadPickerView(isResearcher)
                    else
                      _buildPreviewConfirmView(isResearcher),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildServerBanner() {
    final url = _healthInfo?.baseUrl ?? ApiService.defaultBaseUrl;
    return AppCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm + 2,
      ),
      onTap: () => showServerUrlDialog(context, onSaved: _loadContext),
      child: Row(
        children: [
          Icon(
            _serverOnline ? Icons.cloud_done_outlined : Icons.cloud_off_rounded,
            size: 18,
            color: _serverOnline ? AppColors.success : AppColors.textSecondary,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _serverOnline
                      ? 'API P1 + SVM Terhubung (${_healthInfo?.nFeatures ?? 46} fitur)'
                      : 'Server API Belum Terhubung (Mode Simulasi)',
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.deepNavy,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  url,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.small,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          Text(
            'Atur',
            style: AppTextStyles.caption.copyWith(
              color: AppColors.primaryBlue,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUploadPickerView(bool isResearcher) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildServerBanner(),
        const SizedBox(height: AppSpacing.md),

        // Upload area dalam Blue Tint (DESIGN.md 9.6) — dapat diketuk langsung untuk upload
        Material(
          color: AppColors.blueTint,
          borderRadius: AppRadius.largeCardRadius,
          child: InkWell(
            onTap: _uploadImage,
            borderRadius: AppRadius.largeCardRadius,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xl,
                vertical: AppSpacing.xxxl,
              ),
              decoration: BoxDecoration(
                borderRadius: AppRadius.largeCardRadius,
                border: Border.all(
                  color: AppColors.softBlue,
                  width: 1.4,
                ),
              ),
              child: Column(
                children: [
                  Container(
                    width: 74,
                    height: 74,
                    decoration: const BoxDecoration(
                      color: AppColors.surface,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: const LucideIcon(
                      LucideGlyph.uploadCloud,
                      size: 34,
                      color: AppColors.primaryBlue,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    'Upload Citra Sampel Darah',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.h3.copyWith(color: AppColors.deepNavy),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Pilih berkas citra sel apusan darah tipis (PNG/JPG) dari perangkat Anda. Citra akan dianalisis menggunakan model terbaik P1 + SVM.',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.body.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xl),

        AppPrimaryButton(
          label: 'Upload Gambar',
          icon: Icons.upload_file_outlined,
          onPressed: _uploadImage,
        ),

        const SizedBox(height: AppSpacing.sectionGap),

        // Preset sampel simulasi untuk kemudahan demo/pengujian tanpa foto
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
                      'Coba dengan Sampel Simulasi',
                      style: AppTextStyles.bodySemiBold.copyWith(
                        color: AppColors.deepNavy,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Gunakan sampel referensi berikut untuk menguji alur konfirmasi dan tampilan hasil analisis.',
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
                            Icons.arrow_forward_ios_rounded,
                            size: 14,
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

        // Disclaimer ringkas
        Text(
          AppConstants.aiDisclaimerShort,
          textAlign: TextAlign.center,
          style: AppTextStyles.small.copyWith(color: AppColors.textSecondary),
        ),
      ],
    );
  }

  Widget _buildPreviewConfirmView(bool isResearcher) {
    final q = _qualityReport;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 1. Pratinjau Citra Besar & Jelas (DESIGN.md 9.6)
        AppCard(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'Pratinjau Citra',
                      style: AppTextStyles.bodySemiBold.copyWith(
                        color: AppColors.deepNavy,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _uploadImage,
                    icon: const Icon(Icons.upload_file_outlined, size: 17),
                    label: const Text('Ganti Gambar'),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              ClipRRect(
                borderRadius: AppRadius.buttonRadius,
                child: Container(
                  height: 240,
                  color: AppColors.deepNavy,
                  alignment: Alignment.center,
                  child: _selectedBytes != null
                      ? Image.memory(
                          _selectedBytes!,
                          width: double.infinity,
                          height: 240,
                          fit: BoxFit.contain,
                        )
                      : Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const LucideIcon(
                              LucideGlyph.microscope,
                              size: 48,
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

        // 2. Informasi Pemeriksaan Kualitas Citra (DESIGN.md 9.6)
        if (q != null)
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Pemeriksaan Kualitas Citra',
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

        // 3. Info Pipeline Aktif (Model Tunggal Terbaik P1 + SVM)
        const SizedBox(height: AppSpacing.lg),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'Model Aktif (Terbaik)',
                      style: AppTextStyles.bodySemiBold.copyWith(
                        color: AppColors.deepNavy,
                      ),
                    ),
                  ),
                  AppStatusBadge(
                    label: _serverOnline ? 'Server Online' : 'Mode Simulasi',
                    color: _serverOnline ? AppColors.success : AppColors.info,
                    backgroundColor: _serverOnline
                        ? AppColors.successTint
                        : AppColors.infoTint,
                    icon: _serverOnline
                        ? Icons.cloud_done_outlined
                        : Icons.science_outlined,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.blueTint,
                  borderRadius: AppRadius.inputRadius,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'P1 K-Means (CIE L*a*b* + Morfologi) + SVM Linear (C=10)',
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.deepNavy,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Pipeline tetap: Resize 128x128 + CLAHE, segmentasi P1, ekstraksi ${_healthInfo?.nFeatures ?? 46} fitur handcrafted, klasifikasi SVM.',
                      style: AppTextStyles.small.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (isResearcher || !_serverOnline) ...[
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Endpoint: ${_healthInfo?.baseUrl ?? ApiService.defaultBaseUrl}/predict',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.small,
                      ),
                    ),
                    TextButton(
                      onPressed: () =>
                          showServerUrlDialog(context, onSaved: _loadContext),
                      child: const Text('Ubah Server'),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),

        const SizedBox(height: AppSpacing.xl),

        // 4. Tombol Konfirmasi Eksplisit (DESIGN.md 8.3 & 9.6)
        AppPrimaryButton(
          label: 'Konfirmasi & Mulai Analisis',
          icon: Icons.play_arrow_rounded,
          onPressed: (q?.isReady ?? true) ? _confirmAndAnalyze : null,
        ),
        const SizedBox(height: AppSpacing.md),
        AppOutlinedButton(
          label: 'Upload Gambar Lain',
          icon: Icons.upload_file_outlined,
          onPressed: _uploadImage,
        ),
        const SizedBox(height: AppSpacing.xs),
        TextButton(
          onPressed: _clearSelection,
          child: const Text('Batal'),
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
