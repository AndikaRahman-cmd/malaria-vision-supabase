import 'package:flutter/material.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../models/scan_record.dart';
import '../../services/research_service.dart';
import '../../services/scan_service.dart';
import '../../shared/components/app_components.dart';
import '../../shared/widgets/app_icons.dart';
import '../profile_screen.dart';
import '../research_notes_screen.dart';
import '../scan_detail_screen.dart';
import '../settings_screen.dart';

/// Halaman Beranda — Research Dashboard sesuai DESIGN.md 9.4.
/// Akses Profil Peneliti berada di sudut kanan atas header.
class HomeScreen extends StatefulWidget {
  final ValueChanged<int> onSwitchTab;

  const HomeScreen({super.key, required this.onSwitchTab});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<ScanRecord> _recentScans = [];
  int _totalScans = 0;
  int _parasitizedCount = 0;
  int _uninfectedCount = 0;
  int _researchNotesCount = 0;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
    ScanService.revision.addListener(_load);
    ResearchService.revision.addListener(_load);
  }

  @override
  void dispose() {
    ScanService.revision.removeListener(_load);
    ResearchService.revision.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final results = await Future.wait<dynamic>([
        ScanService.fetchHistory(limit: 100),
        ResearchService.fetchAll(),
      ]);
      if (!mounted) return;
      final history = results[0] as List<ScanRecord>;
      final notes = results[1] as List;
      final infected = history.where((r) => r.isParasitized).length;
      setState(() {
        _recentScans = history.take(3).toList();
        _totalScans = history.length;
        _parasitizedCount = infected;
        _uninfectedCount = history.length - infected;
        _researchNotesCount = notes.length;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _openProfile() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const ProfileScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.primaryBlue,
          onRefresh: _load,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.pageHorizontal,
              AppSpacing.md,
              AppSpacing.pageHorizontal,
              AppSpacing.xxxl,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1. Header: Logo & Typography CytoMal + Profile Icon kanan atas
                Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.asset(
                        AppConstants.appIconAsset,
                        width: 40,
                        height: 40,
                        fit: BoxFit.cover,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            AppConstants.appName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.h3.copyWith(
                              color: AppColors.deepNavy,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.3,
                            ),
                          ),
                          Text(
                            AppConstants.appTagline,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.small.copyWith(
                              color: AppColors.primaryBlue,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Semantics(
                      button: true,
                      label: 'Buka Profil dan Pengaturan Akun',
                      child: InkWell(
                        onTap: _openProfile,
                        borderRadius: AppRadius.circularRadius,
                        child: Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: AppColors.blueTint,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppColors.softBlue.withValues(alpha: 0.45),
                            ),
                          ),
                          alignment: Alignment.center,
                          child: const LucideIcon(
                            LucideGlyph.userRound,
                            size: 20,
                            color: AppColors.primaryBlue,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xl),

                // 2. Primary Detection Section (DESIGN.md 9.4)
                AppCard(
                  color: AppColors.surface,
                  borderColor: AppColors.border,
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: AppColors.blueTint,
                              borderRadius: AppRadius.buttonRadius,
                            ),
                            alignment: Alignment.center,
                            child: const LucideIcon(
                              LucideGlyph.microscope,
                              size: 22,
                              color: AppColors.primaryBlue,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Analisis Citra Mikroskopis',
                                  style: AppTextStyles.h4.copyWith(
                                    color: AppColors.deepNavy,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Deteksi sel malaria berbantuan AI',
                                  style: AppTextStyles.caption,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        'Unggah citra apusan darah tipis untuk menjalankan segmentasi, ekstraksi fitur, dan prediksi kelas sel secara terstruktur.',
                        style: AppTextStyles.body.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      AppPrimaryButton(
                        label: 'Mulai Deteksi Malaria',
                        icon: Icons.add_a_photo_outlined,
                        onPressed: () => widget.onSwitchTab(1),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.sectionGap),

                // 3. Research Overview (DESIGN.md 9.4 — ringkas & terstruktur)
                Text(
                  'Ringkasan Penelitian',
                  style: AppTextStyles.h4.copyWith(color: AppColors.deepNavy),
                ),
                const SizedBox(height: AppSpacing.md),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: AppSpacing.md,
                  mainAxisSpacing: AppSpacing.md,
                  childAspectRatio: 1.65,
                  children: [
                    _OverviewMetricCard(
                      label: 'Total Deteksi',
                      value: _loading ? '—' : '$_totalScans',
                      unit: 'sampel',
                      icon: Icons.science_outlined,
                      onTap: () => widget.onSwitchTab(2),
                    ),
                    _OverviewMetricCard(
                      label: 'Parasitized',
                      value: _loading ? '—' : '$_parasitizedCount',
                      unit: 'sampel',
                      icon: Icons.warning_amber_rounded,
                      valueColor: AppColors.danger,
                      onTap: () => widget.onSwitchTab(2),
                    ),
                    _OverviewMetricCard(
                      label: 'Uninfected',
                      value: _loading ? '—' : '$_uninfectedCount',
                      unit: 'sampel',
                      icon: Icons.verified_user_outlined,
                      valueColor: AppColors.success,
                      onTap: () => widget.onSwitchTab(2),
                    ),
                    _OverviewMetricCard(
                      label: 'Catatan Riset',
                      value: _loading ? '—' : '$_researchNotesCount',
                      unit: 'dokumen',
                      icon: Icons.menu_book_outlined,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const ResearchNotesScreen(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sectionGap),

                // 4. Quick Access (DESIGN.md 9.4)
                Text(
                  'Akses Cepat',
                  style: AppTextStyles.h4.copyWith(color: AppColors.deepNavy),
                ),
                const SizedBox(height: AppSpacing.md),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: AppSpacing.md,
                  mainAxisSpacing: AppSpacing.md,
                  childAspectRatio: 1.28,
                  children: [
                    _QuickAccessTile(
                      title: 'Deteksi Baru',
                      subtitle: 'Unggah citra sel',
                      glyph: LucideGlyph.uploadCloud,
                      onTap: () => widget.onSwitchTab(1),
                    ),
                    _QuickAccessTile(
                      title: 'Riwayat Deteksi',
                      subtitle: 'Jelajahi rekaman',
                      glyph: LucideGlyph.history,
                      onTap: () => widget.onSwitchTab(2),
                    ),
                    _QuickAccessTile(
                      title: 'Catatan Riset',
                      subtitle: 'Dokumentasi analisis',
                      glyph: LucideGlyph.notebookPen,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const ResearchNotesScreen(),
                        ),
                      ),
                    ),
                    _QuickAccessTile(
                      title: 'Pengaturan',
                      subtitle: 'Server AI & privasi',
                      glyph: LucideGlyph.shieldCheck,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const SettingsScreen(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sectionGap),

                // 5. Recent Detections (DESIGN.md 9.4)
                AppSectionHeader(
                  title: 'Deteksi Terbaru',
                  actionLabel: 'Lihat Semua',
                  onAction: () => widget.onSwitchTab(2),
                ),
                const SizedBox(height: AppSpacing.md),
                if (_loading)
                  const AppCard(
                    child: AppLoadingState(title: 'Memuat deteksi terbaru...'),
                  )
                else if (_recentScans.isEmpty)
                  AppCard(
                    color: AppColors.blueTint,
                    borderColor: AppColors.softBlue.withValues(alpha: 0.4),
                    onTap: () => widget.onSwitchTab(1),
                    child: Row(
                      children: [
                        const LucideIcon(
                          LucideGlyph.microscope,
                          size: 22,
                          color: AppColors.primaryBlue,
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Belum ada rekaman deteksi',
                                style: AppTextStyles.bodySemiBold.copyWith(
                                  color: AppColors.deepNavy,
                                ),
                              ),
                              Text(
                                'Unggah citra mikroskopis untuk memulai analisis pertama Anda.',
                                style: AppTextStyles.caption,
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.arrow_forward_rounded,
                          size: 18,
                          color: AppColors.primaryBlue,
                        ),
                      ],
                    ),
                  )
                else
                  ..._recentScans.map(
                    (record) => Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.md),
                      child: AppCard(
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => ScanDetailScreen(record: record),
                          ),
                        ),
                        padding: const EdgeInsets.all(AppSpacing.md + 2),
                        child: Row(
                          children: [
                            RecordImage(
                              bytes: record.imageBytes,
                              url: record.imageUrl,
                              isParasitized: record.isParasitized,
                              width: 54,
                              height: 54,
                              radius: AppRadius.button,
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          record.sampleCode ??
                                              'Sampel Pemeriksaan',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: AppTextStyles.bodySemiBold
                                              .copyWith(
                                                color: AppColors.deepNavy,
                                              ),
                                        ),
                                      ),
                                      Text(
                                        '${record.confidence.toStringAsFixed(1)}%',
                                        style: AppTextStyles.label.copyWith(
                                          color: AppColors.primaryBlue,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  record.isParasitized
                                      ? AppStatusBadge.parasitized(
                                          technical: true,
                                        )
                                      : AppStatusBadge.uninfected(
                                          technical: true,
                                        ),
                                  const SizedBox(height: 5),
                                  Text(
                                    '${record.method.toUpperCase()} • ${formatDateTime(record.createdAt)}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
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

                const SizedBox(height: AppSpacing.xs),
                AppCard(
                  color: AppColors.blueTint,
                  borderColor: AppColors.softBlue.withValues(alpha: 0.45),
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.info_outline_rounded,
                        size: 18,
                        color: AppColors.primaryBlue,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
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
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _OverviewMetricCard extends StatelessWidget {
  final String label;
  final String value;
  final String unit;
  final IconData icon;
  final Color? valueColor;
  final VoidCallback? onTap;

  const _OverviewMetricCard({
    required this.label,
    required this.value,
    required this.unit,
    required this.icon,
    this.valueColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final child = Container(
      padding: const EdgeInsets.all(AppSpacing.md + 2),
      decoration: BoxDecoration(
        color: AppColors.blueTint,
        borderRadius: AppRadius.cardRadius,
        border: Border.all(
          color: AppColors.softBlue.withValues(alpha: 0.35),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: AppColors.primaryBlue),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.small.copyWith(
                    color: AppColors.deepNavy,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                value,
                style: AppTextStyles.h2.copyWith(
                  color: valueColor ?? AppColors.primaryBlue,
                ),
              ),
              const SizedBox(width: 4),
              Text(
                unit,
                style: AppTextStyles.small.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
    if (onTap == null) return child;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.cardRadius,
        child: child,
      ),
    );
  }
}

class _QuickAccessTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final LucideGlyph glyph;
  final VoidCallback onTap;

  const _QuickAccessTile({
    required this.title,
    required this.subtitle,
    required this.glyph,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(AppSpacing.md + 2),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.blueTint,
              borderRadius: AppRadius.buttonRadius,
            ),
            alignment: Alignment.center,
            child: LucideIcon(glyph, size: 22, color: AppColors.primaryBlue),
          ),
          const SizedBox(height: AppSpacing.sm + 2),
          Text(
            title,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.bodySemiBold.copyWith(
              color: AppColors.deepNavy,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.small,
          ),
        ],
      ),
    );
  }
}
