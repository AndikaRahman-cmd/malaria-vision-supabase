import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../core/konstanta.dart';
import '../core/tema/tema.dart';
import '../models/hasil_analisis.dart';
import '../services/api.dart';
import '../services/preferensi.dart';
import '../services/cek_gambar.dart';
import '../widgets/komponen.dart';
import '../widgets/ikon.dart';
import 'hasil_deteksi.dart';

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

  bool _analyzing = false;
  String? _analysisErrorTitle;
  String? _analysisError;
  bool _isConnectionError = false;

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
      // Untuk galeri, kirim citra PNG/JPG asli tanpa re-encode JPEG agar fitur GLCM/LBP
      // dan latar gelap dataset NIH identik dengan evaluasi Google Colab.
      final picked = source == ImageSource.gallery
          ? await _picker.pickImage(source: source)
          : await _picker.pickImage(
              source: source,
              maxWidth: 1024,
              maxHeight: 1024,
              imageQuality: 95,
            );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      final report = await ImageQualityService.inspect(bytes);
      if (!mounted) return;
      setState(() {
        _selectedBytes = bytes;
        _selectedFileName = picked.name;
        _qualityReport = report;
        _analysisErrorTitle = null;
        _analysisError = null;
        _isConnectionError = false;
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

  void _clearSelection() {
    setState(() {
      _selectedBytes = null;
      _selectedFileName = null;
      _qualityReport = null;
      _analysisErrorTitle = null;
      _analysisError = null;
      _isConnectionError = false;
    });
  }

  Future<void> _confirmAndAnalyze() async {
    final bytes = _selectedBytes;
    if (bytes == null) return;
    setState(() {
      _analyzing = true;
      _analysisErrorTitle = null;
      _analysisError = null;
      _isConnectionError = false;
    });

    try {
      final json = await ApiService.predict(
        imageBytes: bytes,
        filename: _selectedFileName ?? 'sample.png',
        includeVisual: true,
      );
      final visuals = Map<String, dynamic>.from(
        (json['visuals'] as Map?) ?? const {},
      );
      final maskBytes = ApiService.decodeBase64Image(
        (visuals['mask_p1_png'] as String?) ??
            (json['mask_base64'] as String?),
      );
      final contourOverlayBytes = ApiService.decodeBase64Image(
        visuals['contour_overlay_png'] as String?,
      );
      final claheBytes = ApiService.decodeBase64Image(
        visuals['preprocessed_clahe_png'] as String?,
      );
      final result = SegmentationAnalysisResult.fromBackend(
        json,
        method: SegmentationMethod.p1,
        classifier: ClassifierType.svm,
      );

      final showNotif = await AppPreferences.isAnalysisNotificationsEnabled();
      if (!mounted) return;
      setState(() => _analyzing = false);

      if (showNotif) {
        showAppSnackBar(
          context,
          'Analisis selesai: ${result.predictedClass.label} (${result.confidence.toStringAsFixed(1)}%).',
          isSuccess: !result.predictedClass.isInfected,
        );
      }

      final goHistory = await Navigator.of(context).push<bool>(
        MaterialPageRoute<bool>(
          builder: (_) => DetectionResultScreen(
            analysis: result,
            imageBytes: bytes,
            preprocessedClaheBytes: claheBytes,
            maskBytes: maskBytes,
            contourOverlayBytes: contourOverlayBytes,
            qualityReport: _qualityReport,
            fileName: _selectedFileName,
            isSimulation: false,
            analyzedAt: DateTime.now(),
            heroTag: 'detection-cell-preview',
          ),
        ),
      );
      if (goHistory == true && mounted) {
        widget.onGoToHistory?.call();
      }
    } on ApiServerException catch (e) {
      if (!mounted) return;
      setState(() {
        _analyzing = false;
        _analysisErrorTitle = e.isInvalidMalariaImage
            ? 'Citra Bukan Sel Malaria'
            : 'Analisis Gagal';
        _analysisError = e.message;
        _isConnectionError = false;
      });
    } catch (_) {
      final baseUrl = await ApiService.getBaseUrl();
      if (!mounted) return;
      setState(() {
        _analyzing = false;
        _analysisErrorTitle = 'Server API Tidak Terjangkau';
        _analysisError =
            'Tidak dapat terhubung ke server AI ($baseUrl). Pastikan server FastAPI P1 + SVM sedang berjalan dan alamat server sudah benar.';
        _isConnectionError = true;
      });
      await _checkServer();
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasSelection = _selectedBytes != null;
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
                    : const LucideIcon(
                        LucideGlyph.microscope,
                        size: 44,
                        color: AppColors.softBlue,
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
                  'Memvalidasi citra sel darah merah, menjalankan segmentasi P1 K-Means, dan klasifikasi SVM. Mohon tunggu sebentar.',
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
                'Pilih citra satu sel apusan darah tipis (gaya dataset NIH) dari galeri atau kamera. Citra selain sel darah mikroskopis akan ditolak secara otomatis.',
                textAlign: TextAlign.center,
                style: AppTextStyles.body.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              InkWell(
                onTap: () => showServerUrlDialog(context, onSaved: _checkServer),
                borderRadius: AppRadius.circularRadius,
                child: AppStatusBadge(
                  label: statusLabel,
                  color: online ? AppColors.success : AppColors.warning,
                  backgroundColor: online
                      ? AppColors.successTint
                      : AppColors.warningTint,
                  icon: online
                      ? Icons.cloud_done_outlined
                      : Icons.cloud_off_rounded,
                ),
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

        const SizedBox(height: AppSpacing.xl),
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
                Row(
                  children: [
                    const Icon(
                      Icons.error_outline_rounded,
                      size: 18,
                      color: AppColors.danger,
                    ),
                    const SizedBox(width: AppSpacing.xs + 2),
                    Expanded(
                      child: Text(
                        _analysisErrorTitle ?? 'Analisis Gagal',
                        style: AppTextStyles.bodySemiBold.copyWith(
                          color: AppColors.danger,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  _analysisError!,
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.deepNavy,
                    height: 1.45,
                  ),
                ),
                if (_isConnectionError) ...[
                  const SizedBox(height: AppSpacing.sm),
                  TextButton.icon(
                    onPressed: () =>
                        showServerUrlDialog(context, onSaved: _checkServer),
                    icon: const Icon(Icons.dns_outlined, size: 16),
                    label: const Text('Atur Alamat Server'),
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(0, 36),
                    ),
                  ),
                ],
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
              Hero(
                tag: 'detection-cell-preview',
                child: ClipRRect(
                  borderRadius: AppRadius.buttonRadius,
                  child: Container(
                    height: 235,
                    color: AppColors.deepNavy,
                    alignment: Alignment.center,
                    child: Image.memory(
                      _selectedBytes!,
                      width: double.infinity,
                      height: 235,
                      fit: BoxFit.contain,
                    ),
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
          onTap: () => showServerUrlDialog(context, onSaved: _checkServer),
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
                      _healthInfo?.summaryLabel ?? 'Server Offline',
                      style: AppTextStyles.small,
                    ),
                  ],
                ),
              ),
              AppStatusBadge(
                label: online ? 'Online' : 'Offline',
                color: online ? AppColors.success : AppColors.warning,
                backgroundColor: online
                    ? AppColors.successTint
                    : AppColors.warningTint,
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
