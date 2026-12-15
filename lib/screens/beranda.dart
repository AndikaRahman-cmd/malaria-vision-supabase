import 'package:flutter/material.dart';

import '../core/konstanta.dart';
import '../core/tema/tema.dart';
import '../models/riwayat_scan.dart';
import '../services/catatan_service.dart';
import '../services/riwayat_service.dart';
import '../widgets/komponen.dart';
import '../widgets/ikon.dart';
import '../widgets/kartu_evaluasi.dart';
import 'profil.dart';
import 'catatan_riset.dart';
import 'detail_riwayat.dart';
import 'pengaturan.dart';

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
  EvaluationMetrics _evalMetrics = const EvaluationMetrics(
    tp: 0,
    fp: 0,
    fn: 0,
    tn: 0,
  );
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
      final eval = EvaluationMetrics.fromRecords(history);
      setState(() {
        _recentScans = history.take(3).toList();
        _totalScans = history.length;
        _parasitizedCount = infected;
        _uninfectedCount = history.length - infected;
        _researchNotesCount = notes.length;
        _evalMetrics = eval;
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

                // 2. Research Overview (DESIGN.md 9.4 — ringkas & terstruktur)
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

                // 2B. Evaluasi Validasi Ground Truth (Confusion Matrix & Metrik)
                if (!_loading) ...[
                  EvaluationMetricsCard(metrics: _evalMetrics),
                  const SizedBox(height: AppSpacing.sectionGap),
                ],

                // 3. Quick Access (tanpa pintasan Deteksi Baru)
                Text(
                  'Akses Cepat',
                  style: AppTextStyles.h4.copyWith(color: AppColors.deepNavy),
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Expanded(
                      child: _QuickAccessTile(
                        title: 'Riwayat Deteksi',
                        subtitle: 'Jelajahi rekaman',
                        glyph: LucideGlyph.history,
                        onTap: () => widget.onSwitchTab(2),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: _QuickAccessTile(
                        title: 'Catatan Riset',
                        subtitle: 'Dokumentasi analisis',
                        glyph: LucideGlyph.notebookPen,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const ResearchNotesScreen(),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                AppCard(
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const SettingsScreen(),
                    ),
                  ),
                  padding: const EdgeInsets.all(AppSpacing.md + 2),
                  child: Row(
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
                          LucideGlyph.shieldCheck,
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
                              'Pengaturan',
                              style: AppTextStyles.bodySemiBold.copyWith(
                                color: AppColors.deepNavy,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Server AI & privasi',
                              style: AppTextStyles.small,
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right_rounded,
                        size: 20,
                        color: AppColors.textMuted,
                      ),
                    ],
                  ),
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
                            builder: (_) => ScanDetailScreen(
                              record: record,
                              heroTag: 'home-scan-${record.id}',
                            ),
                          ),
                        ),
                        padding: const EdgeInsets.all(AppSpacing.md + 2),
                        child: Row(
                          children: [
                            Hero(
                              tag: 'home-scan-${record.id}',
                              child: RecordImage(
                                bytes: record.imageBytes,
                                url: record.imageUrl,
                                isParasitized: record.isParasitized,
                                width: 54,
                                height: 54,
                                radius: AppRadius.button,
                              ),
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
