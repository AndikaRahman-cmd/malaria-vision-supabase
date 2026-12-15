import 'package:flutter/material.dart';

import '../core/tema/tema.dart';
import '../models/hasil_analisis.dart';

/// Baris ringkas label di kiri dan nilai di kanan (dipakai di Hasil, Detail, dan Pengaturan).
class KeyValueRow extends StatelessWidget {
  final String label;
  final String value;
  final bool showColon;

  const KeyValueRow({
    super.key,
    required this.label,
    required this.value,
    this.showColon = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(showColon ? '$label: ' : label, style: AppTextStyles.caption),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: AppTextStyles.caption.copyWith(
              color: AppColors.deepNavy,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

/// Pilihan chip Label Aktual / Ground Truth (`Belum Diverifikasi`, `Parasitized`, `Uninfected`).
class GroundTruthSelector extends StatelessWidget {
  final String? value;
  final bool enabled;
  final ValueChanged<String?> onChanged;

  const GroundTruthSelector({
    super.key,
    required this.value,
    required this.onChanged,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.xs,
      children: [
        _GtChip(
          label: 'Belum Diverifikasi',
          selected: value == null,
          enabled: enabled,
          onTap: () => onChanged(null),
        ),
        _GtChip(
          label: 'Parasitized',
          selected: value == 'Parasitized',
          enabled: enabled,
          selectedColor: AppColors.danger,
          onTap: () => onChanged('Parasitized'),
        ),
        _GtChip(
          label: 'Uninfected',
          selected: value == 'Uninfected',
          enabled: enabled,
          selectedColor: AppColors.success,
          onTap: () => onChanged('Uninfected'),
        ),
      ],
    );
  }
}

class _GtChip extends StatelessWidget {
  final String label;
  final bool selected;
  final bool enabled;
  final Color selectedColor;
  final VoidCallback onTap;

  const _GtChip({
    required this.label,
    required this.selected,
    required this.enabled,
    this.selectedColor = AppColors.primaryBlue,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: AppRadius.circularRadius,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: selected
              ? selectedColor.withValues(alpha: enabled ? 1.0 : 0.65)
              : AppColors.background,
          borderRadius: AppRadius.circularRadius,
          border: Border.all(
            color: selected ? selectedColor : AppColors.border,
          ),
        ),
        child: Text(
          label,
          style: AppTextStyles.small.copyWith(
            color: selected ? AppColors.surface : AppColors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

/// Visualisasi bar horizontal kontribusi eksak Top-K fitur Linear SVM (`w_i * z_i`).
class SvmXaiContributionList extends StatelessWidget {
  final List<SvmFeatureContribution> items;
  final Color trackColor;

  const SvmXaiContributionList({
    super.key,
    required this.items,
    this.trackColor = AppColors.surface,
  });

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    final maxAbs = items.fold<double>(
      0.001,
      (prev, e) => e.contribution.abs() > prev ? e.contribution.abs() : prev,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: items.map((item) {
        final accent = item.pushesParasitized
            ? AppColors.danger
            : AppColors.success;
        final ratio = (item.contribution.abs() / maxAbs).clamp(0.05, 1.0);
        final sign = item.contribution >= 0 ? '+' : '';
        return Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      item.feature,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.small.copyWith(
                        color: AppColors.deepNavy,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '$sign${item.contribution.toStringAsFixed(3)} (${item.direction})',
                    style: AppTextStyles.small.copyWith(
                      color: accent,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 3),
              ClipRRect(
                borderRadius: AppRadius.circularRadius,
                child: LinearProgressIndicator(
                  value: ratio,
                  minHeight: 5,
                  backgroundColor: trackColor,
                  valueColor: AlwaysStoppedAnimation<Color>(accent),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Nilai: ${item.rawValue.toStringAsFixed(3)} • z: ${item.zScore >= 0 ? '+' : ''}${item.zScore.toStringAsFixed(2)} • bobot w: ${item.svmWeight >= 0 ? '+' : ''}${item.svmWeight.toStringAsFixed(3)}',
                style: AppTextStyles.small.copyWith(
                  color: AppColors.textSecondary,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}
