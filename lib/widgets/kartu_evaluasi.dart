import 'package:flutter/material.dart';

import '../core/tema/tema.dart';
import '../models/riwayat_scan.dart';
import 'komponen.dart';

/// Kartu Evaluasi Validasi Ground Truth (Akurasi, Precision, Recall, F1, dan Confusion Matrix 2x2).
class EvaluationMetricsCard extends StatelessWidget {
  final EvaluationMetrics metrics;

  const EvaluationMetricsCard({super.key, required this.metrics});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Evaluasi Validasi (Ground Truth)',
              style: AppTextStyles.h4.copyWith(color: AppColors.deepNavy),
            ),
            if (metrics.totalVerified > 0)
              AppStatusBadge.info('${metrics.totalVerified} terverifikasi'),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        if (metrics.totalVerified == 0)
          AppCard(
            color: AppColors.surface,
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.fact_check_outlined,
                  size: 20,
                  color: AppColors.primaryBlue,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    'Belum ada sampel berlabel aktual. Isi Label Aktual (Ground Truth) saat menyimpan hasil atau di Detail Rekaman untuk menghitung Akurasi & Confusion Matrix otomatis.',
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.textSecondary,
                      height: 1.45,
                    ),
                  ),
                ),
              ],
            ),
          )
        else
          AppCard(
            padding: const EdgeInsets.all(AppSpacing.md + 2),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    _EvalStatTile(
                      label: 'Akurasi',
                      value: '${metrics.accuracy.toStringAsFixed(1)}%',
                      color: AppColors.primaryBlue,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    _EvalStatTile(
                      label: 'Precision',
                      value: '${metrics.precision.toStringAsFixed(1)}%',
                      color: AppColors.deepNavy,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    _EvalStatTile(
                      label: 'Recall',
                      value: '${metrics.recall.toStringAsFixed(1)}%',
                      color: AppColors.deepNavy,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    _EvalStatTile(
                      label: 'F1-Score',
                      value: '${metrics.f1Score.toStringAsFixed(1)}%',
                      color: AppColors.success,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Confusion Matrix (Aktual vs Prediksi)',
                  style: AppTextStyles.small.copyWith(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Row(
                  children: [
                    _ConfCell(
                      code: 'TP',
                      subtitle: 'Akt + / Pred +',
                      count: metrics.tp,
                      tint: AppColors.successTint,
                      color: AppColors.success,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    _ConfCell(
                      code: 'FP',
                      subtitle: 'Akt - / Pred +',
                      count: metrics.fp,
                      tint: AppColors.dangerTint,
                      color: AppColors.danger,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                Row(
                  children: [
                    _ConfCell(
                      code: 'FN',
                      subtitle: 'Akt + / Pred -',
                      count: metrics.fn,
                      tint: AppColors.warningTint,
                      color: AppColors.warning,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    _ConfCell(
                      code: 'TN',
                      subtitle: 'Akt - / Pred -',
                      count: metrics.tn,
                      tint: AppColors.blueTint,
                      color: AppColors.primaryBlue,
                    ),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _EvalStatTile extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _EvalStatTile({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: AppRadius.inputRadius,
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          children: [
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.bodySemiBold.copyWith(color: color),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.small.copyWith(fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }
}

class _ConfCell extends StatelessWidget {
  final String code;
  final String subtitle;
  final int count;
  final Color tint;
  final Color color;

  const _ConfCell({
    required this.code,
    required this.subtitle,
    required this.count,
    required this.tint,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
        decoration: BoxDecoration(
          color: tint,
          borderRadius: AppRadius.inputRadius,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  code,
                  style: AppTextStyles.caption.copyWith(
                    color: color,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  subtitle,
                  style: AppTextStyles.small.copyWith(fontSize: 10),
                ),
              ],
            ),
            Text(
              '$count',
              style: AppTextStyles.h4.copyWith(color: AppColors.deepNavy),
            ),
          ],
        ),
      ),
    );
  }
}
