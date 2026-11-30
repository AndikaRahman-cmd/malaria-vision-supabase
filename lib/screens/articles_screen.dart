import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../models/article.dart';
import '../../models/scan_record.dart';
import '../../services/article_service.dart';
import '../../shared/components/app_components.dart';
import '../../shared/widgets/app_icons.dart';
import 'article_detail_screen.dart';

/// Halaman Artikel & Edukasi Malaria sesuai DESIGN.md 9.5.
class ArticlesScreen extends StatefulWidget {
  final String initialQuery;

  const ArticlesScreen({super.key, this.initialQuery = ''});

  @override
  State<ArticlesScreen> createState() => _ArticlesScreenState();
}

class _ArticlesScreenState extends State<ArticlesScreen> {
  final _searchCtrl = TextEditingController();
  String _selectedCategory = ArticleCategories.all;

  @override
  void initState() {
    super.initState();
    _searchCtrl.text = widget.initialQuery;
  }

  @override
  void didUpdateWidget(covariant ArticlesScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialQuery.isNotEmpty &&
        widget.initialQuery != oldWidget.initialQuery) {
      _searchCtrl.text = widget.initialQuery;
      _selectedCategory = ArticleCategories.all;
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  IconData _iconForKey(String key) {
    switch (key) {
      case 'thermometer':
        return Icons.thermostat_outlined;
      case 'shield':
        return Icons.bug_report_outlined;
      case 'prevention':
        return Icons.verified_user_outlined;
      case 'research':
        return Icons.biotech_outlined;
      case 'news':
        return Icons.public_outlined;
      default:
        return Icons.science_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchCtrl.text.trim();
    final filtered = ArticleService.fetchAll(
      category: _selectedCategory,
      query: query,
    );
    final showFeatured =
        _selectedCategory == ArticleCategories.all && query.isEmpty;
    final featured = ArticleService.featured;
    final listArticles = showFeatured
        ? filtered.where((a) => a.id != featured.id).toList()
        : filtered;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Artikel & Edukasi')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.pageHorizontal,
            AppSpacing.sm,
            AppSpacing.pageHorizontal,
            AppSpacing.xxxl,
          ),
          children: [
            // Search bar
            TextField(
              controller: _searchCtrl,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Cari topik, gejala, atau penelitian malaria...',
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  size: 20,
                  color: AppColors.textMuted,
                ),
                suffixIcon: _searchCtrl.text.isNotEmpty
                    ? IconButton(
                        tooltip: 'Hapus pencarian',
                        icon: const Icon(
                          Icons.close_rounded,
                          size: 18,
                          color: AppColors.textSecondary,
                        ),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() {});
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: AppRadius.circularRadius,
                  borderSide: const BorderSide(color: AppColors.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: AppRadius.circularRadius,
                  borderSide: const BorderSide(color: AppColors.border),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),

            // Category chips
            SizedBox(
              height: 38,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: ArticleCategories.values.length,
                separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
                itemBuilder: (_, i) {
                  final cat = ArticleCategories.values[i];
                  final selected = _selectedCategory == cat;
                  return InkWell(
                    onTap: () => setState(() => _selectedCategory = cat),
                    borderRadius: AppRadius.circularRadius,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.lg,
                      ),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: selected
                            ? AppColors.primaryBlue
                            : AppColors.surface,
                        borderRadius: AppRadius.circularRadius,
                        border: Border.all(
                          color: selected
                              ? AppColors.primaryBlue
                              : AppColors.border,
                        ),
                      ),
                      child: Text(
                        cat,
                        style: AppTextStyles.caption.copyWith(
                          color: selected
                              ? AppColors.surface
                              : AppColors.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: AppSpacing.xl),

            // Featured Article
            if (showFeatured) ...[
              Text(
                'Artikel Utama',
                style: AppTextStyles.h4.copyWith(color: AppColors.deepNavy),
              ),
              const SizedBox(height: AppSpacing.md),
              AppCard(
                padding: EdgeInsets.zero,
                onTap: () => _openDetail(featured),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      height: 146,
                      decoration: const BoxDecoration(
                        color: AppColors.blueTint,
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(AppRadius.card),
                        ),
                      ),
                      alignment: Alignment.center,
                      child: const ClinicalIllustration(
                        type: ClinicalArtType.microscopeScan,
                        width: 170,
                        height: 126,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              AppStatusBadge.info(featured.category),
                              const Spacer(),
                              Text(
                                '${featured.readMinutes} menit baca',
                                style: AppTextStyles.small,
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Text(
                            featured.title,
                            style: AppTextStyles.h4.copyWith(
                              color: AppColors.deepNavy,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs + 2),
                          Text(
                            featured.summary,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.body.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Text(
                            formatDateShort(featured.publishedAt),
                            style: AppTextStyles.small,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.sectionGap),
            ],

            Text(
              showFeatured ? 'Daftar Artikel' : 'Hasil (${listArticles.length})',
              style: AppTextStyles.h4.copyWith(color: AppColors.deepNavy),
            ),
            const SizedBox(height: AppSpacing.md),

            if (listArticles.isEmpty)
              AppEmptyState(
                icon: Icons.article_outlined,
                title: 'Artikel tidak ditemukan',
                subtitle:
                    'Coba gunakan kata kunci lain atau pilih kategori Semua.',
                actionLabel: 'Atur Ulang Filter',
                onAction: () {
                  _searchCtrl.clear();
                  setState(() => _selectedCategory = ArticleCategories.all);
                },
              )
            else
              ...listArticles.map(
                (article) => Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.md),
                  child: AppCard(
                    onTap: () => _openDetail(article),
                    padding: const EdgeInsets.all(AppSpacing.md + 2),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 66,
                          height: 66,
                          decoration: BoxDecoration(
                            color: AppColors.blueTint,
                            borderRadius: AppRadius.buttonRadius,
                          ),
                          child: Icon(
                            _iconForKey(article.illustrationKey),
                            size: 28,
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
                                article.summary,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.caption,
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              Text(
                                '${formatDateShort(article.publishedAt)} • ${article.readMinutes} menit baca',
                                style: AppTextStyles.small,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _openDetail(MalariaArticle article) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ArticleDetailScreen(article: article),
      ),
    );
  }
}
