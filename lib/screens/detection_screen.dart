import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../core/constants/app_constants.dart';
import '../core/theme/app_theme.dart';
import '../models/scan_record.dart';
import '../models/segmentation_result.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';
import '../services/image_quality_service.dart';
import '../shared/components/app_components.dart';
import '../shared/widgets/app_icons.dart';
import 'compare_screen.dart';
import 'detection_result_screen.dart';

/// Halaman Deteksi / Unggah Citra Mikroskopis (DESIGN.md 9.6).
/// Mengikuti alur wajib: pilih sumber → unggah → preview → cek kualitas → konfirmasi → analisis → hasil.
class DetectionScreen extends StatefulWidget {
  const DetectionScreen({super.key});

  @override
  State<DetectionScreen> createState() => _DetectionScreenState();
}

class _DetectionScreenState extends State<DetectionScreen> {
  final ImagePicker _picker = ImagePicker();

  UserProfile? _profile;
  bool _serverOnline = false;

  // State unggahan yang belum dikonfirmasi
  Uint8List? _selectedBytes;
  String? _selectedFileName;
  ImageQualityReport? _qualityReport;
  SpecimenSample? _selectedPreset; // Opsional untuk pengujian simulasi

  // Pengaturan teknis (hanya tampil untuk Peneliti)
  SegmentationMethod _method = SegmentationMethod.p1;
  ClassifierType _classifier = ClassifierType.svm;

  bool _analyzing = false;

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
    final online = await ApiService.isOnline();
    if (!mounted) return;
    setState(() {
      _profile = p;
      _serverOnline = online;
    });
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
      _qualityReport = const ImageQualityReport(
        width: 256,
        height: 256,
        sizeBytes: 48200,
        formatLabel: 'SIMULASI',
        isResolutionAdequate: true,
        isFileSizeAcceptable: true,
        notes: [
          'Sampel contoh preset untuk simulasi alur analisis tanpa file kamera.',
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
    final activeMethod = isResearcher ? _method : SegmentationMethod.p1;
    final activeClf = isResearcher ? _classifier : ClassifierType.svm;

    try {
      SegmentationAnalysisResult result;
      Uint8List? maskBytes;
      bool usedSimulationFallback = false;

      if (_selectedBytes != null) {
        try {
          final json = await ApiService.analyze(
            imageBytes: _selectedBytes!,
            method: activeMethod.code,
            classifier: activeClf.code,
          );
          final maskB64 = json['mask_base64'] as String?;
          if (maskB64 != null && maskB64.isNotEmpty) {
            maskBytes = base64Decode(maskB64);
          }
          result = SegmentationAnalysisResult.fromBackend(
            json,
            method: activeMethod,
            classifier: activeClf,
          );
        } catch (_) {
          // Server belum terjangkau -> fallback simulasi yang jujur & berlabel jelas
          await Future<void>.delayed(const Duration(milliseconds: 850));
          usedSimulationFallback = true;
          final idx = _selectedBytes!.length % 2 == 0 ? 0 : 2;
          result = MockAnalysisRepository.evaluate(
            specimen: MockAnalysisRepository.presetSamples[idx],
            method: activeMethod,
            classifier: activeClf,
          );
        }
      } else {
        await Future<void>.delayed(const Duration(milliseconds: 750));
        usedSimulationFallback = true;
        result = MockAnalysisRepository.evaluate(
          specimen: _selectedPreset!,
          method: activeMethod,
          classifier: activeClf,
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
          if (isResearcher)
            IconButton(
              tooltip: 'Pengaturan Server Backend AI',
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
                    'Sistem sedang memproses segmentasi sel dan ekstraksi fitur. Mohon tunggu sebentar.',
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

  Widget _buildUploadPickerView(bool isResearcher) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Upload area dalam Blue Tint (DESIGN.md 9.6)
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xl,
            vertical: AppSpacing.xxxl,
          ),
          decoration: BoxDecoration(
            color: AppColors.blueTint,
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
                'Unggah Citra Sampel Darah',
                textAlign: TextAlign.center,
                style: AppTextStyles.h3.copyWith(color: AppColors.deepNavy),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Pilih foto apusan darah tipis dari galeri atau ambil langsung melalui kamera. Anda akan meninjau citra sebelum analisis dijalankan.',
                textAlign: TextAlign.center,
                style: AppTextStyles.body.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xl),

        // Dua tombol aksi utama (ala CareSync Lab Tests & Reports)
        AppPrimaryButton(
          label: 'Pilih dari Galeri',
          icon: Icons.photo_library_outlined,
          onPressed: () => _pickImage(ImageSource.gallery),
        ),
        const SizedBox(height: AppSpacing.md),
        AppSecondaryButton(
          label: 'Ambil dari Kamera',
          icon: Icons.camera_alt_outlined,
          onPressed: () => _pickImage(ImageSource.camera),
        ),

        if (isResearcher) ...[
          const SizedBox(height: AppSpacing.md),
          AppOutlinedButton(
            label: 'Bandingkan 4 Metode (B0 / B1 / B2 / P1)',
            icon: Icons.layers_outlined,
            textColor: AppColors.primaryBlue,
            borderColor: AppColors.softBlue,
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const CompareScreen()),
            ),
          ),
        ],

        const SizedBox(height: AppSpacing.sectionGap),

        // Preset sampel simulasi untuk kemudahan demo/pengujian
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
                    onPressed: _clearSelection,
                    icon: const Icon(Icons.refresh_rounded, size: 17),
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

        // 3. Pengaturan Model khusus Peneliti
        if (isResearcher) ...[
          const SizedBox(height: AppSpacing.lg),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Parameter Analisis (Peneliti)',
                      style: AppTextStyles.bodySemiBold.copyWith(
                        color: AppColors.deepNavy,
                      ),
                    ),
                    AppStatusBadge(
                      label: _serverOnline ? 'Server Online' : 'Mode Simulasi',
                      color: _serverOnline
                          ? AppColors.success
                          : AppColors.info,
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
                Text('Metode Segmentasi', style: AppTextStyles.caption),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: SegmentationMethod.values.map((m) {
                    final sel = _method == m;
                    return ChoiceChip(
                      label: Text(m.shortLabel),
                      selected: sel,
                      selectedColor: AppColors.primaryBlue,
                      backgroundColor: AppColors.blueTint,
                      labelStyle: AppTextStyles.caption.copyWith(
                        color: sel ? AppColors.surface : AppColors.deepNavy,
                        fontWeight: FontWeight.w600,
                      ),
                      side: BorderSide.none,
                      onSelected: (_) => setState(() => _method = m),
                    );
                  }).toList(),
                ),
                const SizedBox(height: AppSpacing.md),
                Text('Model Klasifier', style: AppTextStyles.caption),
                const SizedBox(height: AppSpacing.sm),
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
                              horizontal: 10,
                            ),
                            decoration: BoxDecoration(
                              color: sel
                                  ? AppColors.blueTint
                                  : AppColors.background,
                              borderRadius: AppRadius.inputRadius,
                              border: Border.all(
                                color: sel
                                    ? AppColors.primaryBlue
                                    : AppColors.border,
                              ),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              c.label,
                              style: AppTextStyles.caption.copyWith(
                                color: sel
                                    ? AppColors.primaryBlue
                                    : AppColors.textPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ],

        const SizedBox(height: AppSpacing.xl),

        // 4. Tombol Konfirmasi Eksplisit (DESIGN.md 8.3 & 9.6)
        AppPrimaryButton(
          label: 'Konfirmasi & Mulai Analisis',
          icon: Icons.play_arrow_rounded,
          onPressed: (q?.isReady ?? true) ? _confirmAndAnalyze : null,
        ),
        const SizedBox(height: AppSpacing.md),
        AppOutlinedButton(
          label: 'Pilih Gambar Lain',
          onPressed: _clearSelection,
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
