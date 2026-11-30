import 'package:flutter/material.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../models/article.dart';
import '../../models/scan_record.dart';
import '../../services/article_service.dart';
import '../../services/auth_service.dart';
import '../../services/scan_service.dart';
import '../../shared/components/app_components.dart';
import '../../shared/widgets/app_icons.dart';
import '../article_detail_screen.dart';
import '../compare_screen.dart';
import '../research_notes_screen.dart';
import '../scan_detail_screen.dart';

/// Halaman Beranda (Home) bergaya modern clinical ala CareSync + DESIGN.md 9.4.
class HomeScreen extends StatefulWidget {
  final ValueChanged<int> onSwitchTab;
  final ValueChanged<String> onSearchArticles;

  const HomeScreen({
    super.key,
    required this.onSwitchTab,
    required this.onSearchArticles,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _searchCtrl = TextEditingController();
  UserProfile? _profile;
  ScanRecord? _latestScan;
  int _totalScans = 0;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
    ScanService.revision.addListener(_load);
    AuthService.profileRevision.addListener(_load);
  }

  @override
  void dispose() {
    ScanService.revision.removeListener(_load);
    AuthService.profileRevision.removeListener(_load);
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final results = await Future.wait<dynamic>([
        AuthService.fetchProfile(),
        ScanService.fetchHistory(limit: 10),
      ]);
      if (!mounted) return;
      final history = results[1] as List<ScanRecord>;
      setState(() {
        _profile = results[0] as UserProfile?;
        _latestScan = history.isNotEmpty ? history.first : null;
        _totalScans = history.length;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _showImageGuideModal() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: AppRadius.circularRadius,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                'Panduan Citra Mikroskopis',
                style: AppTextStyles.h3.copyWith(color: AppColors.deepNavy),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Agar analisis AI bekerja optimal, pastikan citra sampel darah memenuhi kriteria berikut:',
                style: AppTextStyles.body.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              const _GuidePoint(
                icon: Icons.center_focus_strong_outlined,
                text: 'Fokus tajam pada sel darah merah (apusan darah tipis).',
              ),
              const SizedBox(height: AppSpacing.md),
              const _GuidePoint(
                icon: Icons.wb_sunny_outlined,
                text: 'Pencahayaan mikroskop merata dan tidak terlalu gelap atau silau.',
              ),
              const SizedBox(height: AppSpacing.md),
              const _GuidePoint(
                icon: Icons.crop_free_rounded,
                text: 'Resolusi citra memadai dan menampilkan sel secara jelas.',
              ),
              const SizedBox(height: AppSpacing.lg),
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.blueTint,
                  borderRadius: AppRadius.buttonRadius,
                ),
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
              const SizedBox(height: AppSpacing.xl),
              AppPrimaryButton(
                label: 'Mulai Deteksi Sekarang',
                onPressed: () {
                  Navigator.pop(ctx);
                  widget.onSwitchTab(2);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isResearcher = _profile?.isResearcher ?? false;
    final firstName = _profile?.firstName ?? 'Pengguna';
    final highlights = ArticleService.fetchHighlights(count: 2);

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
                // 1. Top Brand Header ala CareSync
                Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.asset(
                        AppConstants.appIconAsset,
                        width: 34,
                        height: 34,
                        fit: BoxFit.cover,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm + 2),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            AppConstants.appName,
                            style: AppTextStyles.h4.copyWith(
                              color: AppColors.deepNavy,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            AppConstants.appTagline,
                            style: AppTextStyles.small.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Tooltip(
                      message: 'Panduan penggunaan & keterbatasan AI',
                      child: InkWell(
                        onTap: _showImageGuideModal,
                        borderRadius: AppRadius.circularRadius,
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: const BoxDecoration(
                            color: AppColors.blueTint,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.info_outline_rounded,
                            size: 20,
                            color: AppColors.primaryBlue,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),

                // 2. Search Bar (ala CareSync Home)
                TextField(
                  controller: _searchCtrl,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (val) {
                    if (val.trim().isNotEmpty) {
                      widget.onSearchArticles(val.trim());
                      _searchCtrl.clear();
                    }
                  },
                  decoration: InputDecoration(
                    hintText: 'Cari artikel edukasi atau gejala malaria...',
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      size: 20,
                      color: AppColors.textMuted,
                    ),
                    filled: true,
                    fillColor: AppColors.surface,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: AppRadius.circularRadius,
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: AppRadius.circularRadius,
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: AppRadius.circularRadius,
                      borderSide: const BorderSide(
                        color: AppColors.primaryBlue,
                        width: 1.4,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),

                // 3. Greeting + Role Badge
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: const BoxDecoration(
                        color: AppColors.blueTint,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        _profile?.initials ?? 'CM',
                        style: AppTextStyles.label.copyWith(
                          color: AppColors.primaryBlue,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Halo, $firstName',
                            style: AppTextStyles.h3.copyWith(
                              color: AppColors.deepNavy,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            isResearcher
                                ? 'Mode Peneliti • Analisis teknis & dokumentasi aktif'
                                : 'Skrining awal citra mikroskopis malaria berbasis AI',
                            style: AppTextStyles.caption,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),

                // 4. Dual Pill CTA Row (ala CareSync "View Reports" + "View Profile",
                //    dengan Deteksi sebagai Primary CTA sesuai DESIGN.md 9.4)
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 46,
                        child: ElevatedButton.icon(
                          onPressed: () => widget.onSwitchTab(2),
                          icon: const Icon(Icons.add_a_photo_outlined, size: 18),
                          label: const Text('Mulai Deteksi'),
                          style: ElevatedButton.styleFrom(
                            shape: RoundedRectangleBorder(
                              borderRadius: AppRadius.circularRadius,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: SizedBox(
                        height: 46,
                        child: ElevatedButton.icon(
                          onPressed: () => widget.onSwitchTab(3),
                          icon: const Icon(
                            Icons.history_rounded,
                            size: 18,
                            color: AppColors.primaryBlue,
                          ),
                          label: Text(
                            'Riwayat ($_totalScans)',
                            style: AppTextStyles.button.copyWith(
                              fontSize: 14,
                              color: AppColors.primaryBlue,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.blueTint,
                            foregroundColor: AppColors.primaryBlue,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: AppRadius.circularRadius,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),

                // 5. Latest Detection Banner Card (ala CareSync appointment banner)
                _buildLatestDetectionBanner(isResearcher),
                const SizedBox(height: AppSpacing.sectionGap),

                // 6. "Apa yang Anda butuhkan?" — 2x2 Quick Action Grid (CareSync signature!)
                Text(
                  'Apa yang Anda butuhkan?',
                  style: AppTextStyles.h4.copyWith(color: AppColors.deepNavy),
                ),
                const SizedBox(height: AppSpacing.md),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: AppSpacing.md,
                  mainAxisSpacing: AppSpacing.md,
                  childAspectRatio: 1.18,
                  children: isResearcher
                      ? [
                          _QuickActionTile(
                            title: 'Deteksi AI',
                            subtitle: 'Unggah citra sel',
                            glyph: LucideGlyph.microscope,
                            onTap: () => widget.onSwitchTab(2),
                          ),
                          _QuickActionTile(
                            title: 'Catatan Riset',
                            subtitle: 'Dokumentasi analisis',
                            glyph: LucideGlyph.notebookPen,
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => const ResearchNotesScreen(),
                              ),
                            ),
                          ),
                          _QuickActionTile(
                            title: 'Bandingkan Model',
                            subtitle: 'B0, B1, B2 vs P1',
                            glyph: LucideGlyph.layers,
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => const CompareScreen(),
                              ),
                            ),
                          ),
                          _QuickActionTile(
                            title: 'Riwayat Analisis',
                            subtitle: 'Lihat semua hasil',
                            glyph: LucideGlyph.history,
                            onTap: () => widget.onSwitchTab(3),
                          ),
                        ]
                      : [
                          _QuickActionTile(
                            title: 'Deteksi AI',
                            subtitle: 'Unggah citra sel',
                            glyph: LucideGlyph.microscope,
                            onTap: () => widget.onSwitchTab(2),
                          ),
                          _QuickActionTile(
                            title: 'Riwayat Scan',
                            subtitle: 'Lihat hasil tersimpan',
                            glyph: LucideGlyph.history,
                            onTap: () => widget.onSwitchTab(3),
                          ),
                          _QuickActionTile(
                            title: 'Edukasi Malaria',
                            subtitle: 'Gejala & pencegahan',
                            glyph: LucideGlyph.newspaper,
                            onTap: () => widget.onSwitchTab(1),
                          ),
                          _QuickActionTile(
                            title: 'Panduan Citra',
                            subtitle: 'Tips unggah sampel',
                            glyph: LucideGlyph.shieldCheck,
                            onTap: _showImageGuideModal,
                          ),
                        ],
                ),
                const SizedBox(height: AppSpacing.sectionGap),

                // 7. Artikel Pilihan
                AppSectionHeader(
                  title: 'Artikel Pilihan',
                  actionLabel: 'Lihat Semua',
                  onAction: () => widget.onSwitchTab(1),
                ),
                const SizedBox(height: AppSpacing.md),
                ...highlights.map(
                  (article) => Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.md),
                    child: _HomeArticleCard(
                      article: article,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => ArticleDetailScreen(article: article),
                        ),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: AppSpacing.xs),
                // Ringkasan edukasi keterbatasan AI
                AppCard(
                  color: AppColors.blueTint,
                  borderColor: AppColors.softBlue.withValues(alpha: 0.45),
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.medical_information_outlined,
                        size: 20,
                        color: AppColors.primaryBlue,
                      ),
                      const SizedBox(width: AppSpacing.md),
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

  Widget _buildLatestDetectionBanner(bool isResearcher) {
    if (_loading) {
      return AppCard(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Row(
          children: [
            const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.primaryBlue,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Text('Memuat ringkasan terakhir...', style: AppTextStyles.caption),
          ],
        ),
      );
    }

    final latest = _latestScan;
    if (latest == null) {
      return AppCard(
        color: AppColors.blueTint,
        borderColor: AppColors.softBlue.withValues(alpha: 0.4),
        onTap: () => widget.onSwitchTab(2),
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
                    'Belum ada riwayat deteksi',
                    style: AppTextStyles.bodySemiBold.copyWith(
                      color: AppColors.deepNavy,
                    ),
                  ),
                  Text(
                    'Ketuk di sini untuk memulai pemeriksaan pertama Anda.',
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
      );
    }

    return AppCard(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ScanDetailScreen(
            record: latest,
            isResearcher: isResearcher,
          ),
        ),
      ),
      child: Row(
        children: [
          RecordImage(
            bytes: latest.imageBytes,
            url: latest.imageUrl,
            isParasitized: latest.isParasitized,
            width: 50,
            height: 50,
            radius: AppRadius.button,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Deteksi Terakhir',
                  style: AppTextStyles.small.copyWith(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 3),
                latest.isParasitized
                    ? AppStatusBadge.parasitized(technical: isResearcher)
                    : AppStatusBadge.uninfected(technical: isResearcher),
                const SizedBox(height: 4),
                Text(
                  '${latest.sampleCode ?? 'Sampel'} • ${formatDateShort(latest.createdAt)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.small,
                ),
              ],
            ),
          ),
          const Icon(
            Icons.arrow_forward_ios_rounded,
            size: 15,
            color: AppColors.textMuted,
          ),
        ],
      ),
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final LucideGlyph glyph;
  final VoidCallback onTap;

  const _QuickActionTile({
    required this.title,
    required this.subtitle,
    required this.glyph,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: AppColors.blueTint,
              borderRadius: AppRadius.buttonRadius,
            ),
            alignment: Alignment.center,
            child: LucideIcon(
              glyph,
              size: 24,
              color: AppColors.primaryBlue,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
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

class _HomeArticleCard extends StatelessWidget {
  final MalariaArticle article;
  final VoidCallback onTap;

  const _HomeArticleCard({required this.article, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(AppSpacing.md + 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: AppColors.blueTint,
              borderRadius: AppRadius.buttonRadius,
            ),
            alignment: Alignment.center,
            child: const LucideIcon(
              LucideGlyph.newspaper,
              size: 24,
              color: AppColors.primaryBlue,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppStatusBadge.info(article.category),
                const SizedBox(height: AppSpacing.xs + 2),
                Text(
                  article.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodySemiBold.copyWith(
                    color: AppColors.deepNavy,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  '${formatDateShort(article.publishedAt)} • ${article.readMinutes} menit baca',
                  style: AppTextStyles.small,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GuidePoint extends StatelessWidget {
  final IconData icon;
  final String text;
  const _GuidePoint({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: AppColors.blueTint,
            borderRadius: AppRadius.inputRadius,
          ),
          child: Icon(icon, size: 17, color: AppColors.primaryBlue),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 5),
            child: Text(text, style: AppTextStyles.body),
          ),
        ),
      ],
    );
  }
}
