import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../models/article.dart';
import '../models/scan_record.dart';
import '../shared/components/app_components.dart';
import '../shared/widgets/app_icons.dart';

/// Halaman Detail Artikel dengan tata letak editorial bersih (DESIGN.md 9.5).
class ArticleDetailScreen extends StatelessWidget {
  final MalariaArticle article;
  const ArticleDetailScreen({super.key, required this.article});

  ClinicalArtType _artForKey(String key) {
    switch (key) {
      case 'research':
        return ClinicalArtType.cellAnalysis;
      case 'prevention':
      case 'shield':
        return ClinicalArtType.medicalShield;
      case 'news':
        return ClinicalArtType.labReport;
      default:
        return ClinicalArtType.microscopeScan;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Detail Artikel'),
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
              // Cover illustration
              Container(
                height: 184,
                decoration: BoxDecoration(
                  color: AppColors.blueTint,
                  borderRadius: AppRadius.cardRadius,
                  border: Border.all(color: AppColors.border),
                ),
                alignment: Alignment.center,
                child: ClinicalIllustration(
                  type: _artForKey(article.illustrationKey),
                  width: 195,
                  height: 150,
                ),
              ),
              const SizedBox(height: AppSpacing.xl),

              Row(
                children: [
                  AppStatusBadge.info(article.category),
                  const SizedBox(width: AppSpacing.md),
                  Text(
                    '${formatDateShort(article.publishedAt)} • ${article.readMinutes} menit baca',
                    style: AppTextStyles.caption,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),

              Text(
                article.title,
                style: AppTextStyles.h2.copyWith(color: AppColors.deepNavy),
              ),
              const SizedBox(height: AppSpacing.lg),

              // Isi artikel dalam surface bersih agar nyaman dibaca
              AppCard(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var i = 0; i < article.paragraphs.length; i++) ...[
                      Text(
                        article.paragraphs[i],
                        style: AppTextStyles.bodyLarge.copyWith(
                          color: AppColors.textPrimary,
                          height: 1.65,
                        ),
                      ),
                      if (i < article.paragraphs.length - 1)
                        const SizedBox(height: AppSpacing.lg),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),

              // Poin Penting
              AppCard(
                color: AppColors.blueTint,
                borderColor: AppColors.softBlue.withValues(alpha: 0.45),
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Poin Penting',
                      style: AppTextStyles.bodySemiBold.copyWith(
                        color: AppColors.deepNavy,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    ...article.keyPoints.map(
                      (pt) => Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Padding(
                              padding: EdgeInsets.only(top: 2),
                              child: Icon(
                                Icons.check_circle_outline_rounded,
                                size: 17,
                                color: AppColors.primaryBlue,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Text(
                                pt,
                                style: AppTextStyles.body.copyWith(
                                  color: AppColors.deepNavy,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              if (article.references.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.lg),
                AppCard(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Referensi & Sumber Informasi',
                        style: AppTextStyles.bodySemiBold.copyWith(
                          color: AppColors.deepNavy,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      ...article.references.map(
                        (ref) => Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                          child: Text(
                            '• $ref',
                            style: AppTextStyles.caption.copyWith(
                              color: AppColors.textSecondary,
                              height: 1.45,
                            ),
                          ),
                        ),
                      ),
                    ],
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
