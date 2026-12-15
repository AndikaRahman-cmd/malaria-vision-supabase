import 'package:flutter/material.dart';

import '../core/tema/tema.dart';
import '../models/hasil_analisis.dart';
import 'widget_riset.dart';

/// Kartu rincian fitur teknis (Mask QC, Bentuk, Warna & Tekstur, Latensi, dan XAI) khusus Peneliti.
class FeatureBreakdownCard extends StatefulWidget {
  final SegmentationAnalysisResult analysis;

  const FeatureBreakdownCard({super.key, required this.analysis});

  @override
  State<FeatureBreakdownCard> createState() => _FeatureBreakdownCardState();
}

class _FeatureBreakdownCardState extends State<FeatureBreakdownCard> {
  bool _geometryExpanded = false;
  bool _textureExpanded = false;
  bool _latencyExpanded = false;

  @override
  Widget build(BuildContext context) {
    final analysis = widget.analysis;
    final shape = analysis.shape;
    final texture = analysis.colorTexture;
    final latency = analysis.latency;
    final isParasitized = analysis.predictedClass.isInfected;
    final hasBreakdownLatency =
        latency.prepAndSegMs > 0 || latency.featureExtractionMs > 0;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.cardRadius,
        border: Border.all(color: AppColors.border, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.primaryBlue,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Flexible(
                        child: Text(
                          'Ekstraksi Fitur Teknis',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.bodySemiBold.copyWith(
                            color: AppColors.deepNavy,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.xs,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.blueTint,
                    borderRadius: AppRadius.badgeRadius,
                  ),
                  child: Text(
                    'P1 + SVM (${analysis.featureCount} fitur)',
                    style: AppTextStyles.small.copyWith(
                      color: AppColors.primaryBlue,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.border),

          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Row(
              children: [
                Expanded(
                  child: _CompactMetricTile(
                    label: 'Mode Inferensi',
                    value: analysis.isProductionModel
                        ? 'Model Produksi'
                        : 'Heuristik',
                    sublabel: analysis.classifier.label,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: _CompactMetricTile(
                    label: 'Status Mask P1',
                    value: analysis.segFailed ? 'Fallback' : 'Optimal',
                    sublabel: analysis.segFailed
                        ? 'Pakai seluruh citra'
                        : 'K-Means k=3 valid',
                    isWarning: analysis.segFailed,
                  ),
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              0,
              AppSpacing.lg,
              AppSpacing.lg,
            ),
            child: Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.blueTint,
                borderRadius: AppRadius.buttonRadius,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.auto_awesome_outlined,
                        size: 16,
                        color: AppColors.primaryBlue,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Ringkasan Interpretasi Model (XAI)',
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.deepNavy,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    analysis.xaiExplanation,
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.textPrimary,
                      height: 1.45,
                    ),
                  ),
                  if (analysis.xaiTopFeatures.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      'Top-${analysis.xaiTopFeatures.length} Kontribusi Fitur Linear SVM (w × z)',
                      style: AppTextStyles.small.copyWith(
                        color: AppColors.deepNavy,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    SvmXaiContributionList(items: analysis.xaiTopFeatures),
                  ],
                ],
              ),
            ),
          ),
          const Divider(height: 1, color: AppColors.border),

          _buildCollapsibleSection(
            title: analysis.hasDetailedFeatures
                ? '1. Geometri & Morfologi'
                : '1. Kontrol Kualitas Masker (Mask QC)',
            subtitle: analysis.hasDetailedFeatures
                ? 'Area kontur, perimeter, sirkularitas, dan rasio area sel'
                : 'Rasio area masker P1 dan sirkularitas kontur sel',
            isExpanded: _geometryExpanded,
            onToggle: () =>
                setState(() => _geometryExpanded = !_geometryExpanded),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
              child: Column(
                children: [
                  if (analysis.hasDetailedFeatures) ...[
                    _buildMetricRow(
                      label: 'Area Objek',
                      value: '${shape.area.toStringAsFixed(1)} px²',
                      subvalue:
                          'Rasio ${(shape.areaRatio * 100).toStringAsFixed(1)}%',
                      barFraction: shape.areaRatio.clamp(0.0, 1.0),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _buildMetricRow(
                      label: 'Perimeter',
                      value: '${shape.perimeter.toStringAsFixed(1)} px',
                      subvalue: 'Panjang tepi',
                      barFraction: (shape.perimeter / 400.0).clamp(0.0, 1.0),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ] else ...[
                    _buildMetricRow(
                      label: 'Rasio Area Masker',
                      value: '${(shape.areaRatio * 100).toStringAsFixed(1)}%',
                      subvalue: shape.areaRatio.toStringAsFixed(4),
                      barFraction: shape.areaRatio.clamp(0.0, 1.0),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  _buildMetricRow(
                    label: 'Sirkularitas (4π·A/P²)',
                    value: shape.circularity.toStringAsFixed(3),
                    subvalue: shape.circularity > 0.85
                        ? 'Kontur reguler'
                        : 'Kontur ireguler',
                    barFraction: shape.circularity.clamp(0.0, 1.0),
                    highlightColor: shape.circularity > 0.85
                        ? AppColors.success
                        : null,
                  ),
                  if (shape.solidity != null) ...[
                    const SizedBox(height: AppSpacing.md),
                    _buildMetricRow(
                      label: 'Soliditas (Area/Hull)',
                      value: shape.solidity!.toStringAsFixed(3),
                      subvalue: 'Kepadatan kontur',
                      barFraction: shape.solidity!.clamp(0.0, 1.0),
                    ),
                  ],
                ],
              ),
            ),
          ),

          if (analysis.hasDetailedFeatures) ...[
            const Divider(height: 1, color: AppColors.border),
            _buildCollapsibleSection(
              title: '2. Warna CIE Lab & Tekstur (GLCM/LBP)',
              subtitle:
                  'Sebaran luminansi, kromatin Giemsa, dan tekstur mikro',
              isExpanded: _textureExpanded,
              onToggle: () =>
                  setState(() => _textureExpanded = !_textureExpanded),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
                child: Column(
                  children: [
                    _buildMetricRow(
                      label: 'GLCM Contrast (d=1)',
                      value: texture.glcmContrast.toStringAsFixed(2),
                      subvalue: isParasitized
                          ? 'Kontras tinggi'
                          : 'Stroma homogen',
                      barFraction: (texture.glcmContrast / 30.0).clamp(
                        0.0,
                        1.0,
                      ),
                      highlightColor: isParasitized ? AppColors.danger : null,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _buildMetricRow(
                      label: 'GLCM Homogeneity (d=1)',
                      value: texture.glcmHomogeneity.toStringAsFixed(3),
                      subvalue: 'IDM',
                      barFraction: texture.glcmHomogeneity.clamp(0.0, 1.0),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _buildMetricRow(
                      label: 'CIE L* Lightness',
                      value:
                          '${texture.meanL.toStringAsFixed(1)} (σ ${texture.stdL.toStringAsFixed(1)})',
                      subvalue: 'Luminansi',
                      barFraction: (texture.stdL / 25.0).clamp(0.0, 1.0),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _buildMetricRow(
                      label: 'CIE a* Chroma',
                      value: texture.meanA.toStringAsFixed(2),
                      subvalue: 'Kromatin Giemsa',
                      barFraction: (texture.meanA.abs() / 30.0).clamp(0.0, 1.0),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _buildMetricRow(
                      label: 'LBP Uniform Energy',
                      value: texture.lbpEnergy.toStringAsFixed(4),
                      subvalue: 'P=8, R=1',
                      barFraction: (texture.lbpEnergy / 0.8).clamp(0.0, 1.0),
                    ),
                  ],
                ),
              ),
            ),
          ],

          const Divider(height: 1, color: AppColors.border),
          _buildCollapsibleSection(
            title: analysis.hasDetailedFeatures
                ? '3. Waktu Eksekusi Pipeline'
                : '2. Waktu Eksekusi Pipeline',
            subtitle: 'Latensi pemrosesan P1 + ekstraksi 46 fitur + SVM',
            isExpanded: _latencyExpanded,
            onToggle: () =>
                setState(() => _latencyExpanded = !_latencyExpanded),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Total Latensi', style: AppTextStyles.bodyMedium),
                      Text(
                        '${latency.totalMs} ms',
                        style: AppTextStyles.bodySemiBold.copyWith(
                          color: AppColors.primaryBlue,
                        ),
                      ),
                    ],
                  ),
                  if (hasBreakdownLatency) ...[
                    const SizedBox(height: AppSpacing.sm),
                    ClipRRect(
                      borderRadius: AppRadius.badgeRadius,
                      child: SizedBox(
                        height: 8,
                        child: Row(
                          children: [
                            Expanded(
                              flex: latency.prepAndSegMs.clamp(1, 1000),
                              child: Container(color: AppColors.deepNavy),
                            ),
                            Expanded(
                              flex: latency.featureExtractionMs.clamp(1, 1000),
                              child: Container(color: AppColors.primaryBlue),
                            ),
                            Expanded(
                              flex: latency.classificationMs.clamp(1, 1000),
                              child: Container(color: AppColors.softBlue),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Wrap(
                      spacing: AppSpacing.md,
                      runSpacing: AppSpacing.xs,
                      children: [
                        _buildLatencyLegend(
                          'Praproses & P1',
                          '${latency.prepAndSegMs} ms',
                          AppColors.deepNavy,
                        ),
                        _buildLatencyLegend(
                          '46 Fitur',
                          '${latency.featureExtractionMs} ms',
                          AppColors.primaryBlue,
                        ),
                        _buildLatencyLegend(
                          'Inferensi SVM',
                          '${latency.classificationMs} ms',
                          AppColors.softBlue,
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCollapsibleSection({
    required String title,
    required String subtitle,
    required bool isExpanded,
    required VoidCallback onToggle,
    required Widget child,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InkWell(
          onTap: onToggle,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.md,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: AppTextStyles.bodySemiBold.copyWith(
                          color: AppColors.deepNavy,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(subtitle, style: AppTextStyles.caption),
                    ],
                  ),
                ),
                Icon(
                  isExpanded
                      ? Icons.keyboard_arrow_up_rounded
                      : Icons.keyboard_arrow_down_rounded,
                  size: 20,
                  color: AppColors.textSecondary,
                ),
              ],
            ),
          ),
        ),
        if (isExpanded) child,
      ],
    );
  }

  Widget _buildMetricRow({
    required String label,
    required String value,
    required String subvalue,
    required double barFraction,
    Color? highlightColor,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w500,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Text(
              value,
              style: AppTextStyles.caption.copyWith(
                fontWeight: FontWeight.w700,
                color: highlightColor ?? AppColors.deepNavy,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              '($subvalue)',
              style: AppTextStyles.small.copyWith(
                color: highlightColor ?? AppColors.textSecondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: AppRadius.circularRadius,
          child: LinearProgressIndicator(
            value: barFraction,
            minHeight: 5,
            backgroundColor: AppColors.blueTint,
            valueColor: AlwaysStoppedAnimation<Color>(
              highlightColor ?? AppColors.primaryBlue,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLatencyLegend(String label, String value, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text('$label: ', style: AppTextStyles.small),
        Text(
          value,
          style: AppTextStyles.small.copyWith(
            fontWeight: FontWeight.w700,
            color: AppColors.deepNavy,
          ),
        ),
      ],
    );
  }
}

class _CompactMetricTile extends StatelessWidget {
  final String label;
  final String value;
  final String sublabel;
  final bool isWarning;

  const _CompactMetricTile({
    required this.label,
    required this.value,
    required this.sublabel,
    this.isWarning = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: isWarning ? AppColors.warningTint : AppColors.blueTint,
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
            style: AppTextStyles.bodySemiBold.copyWith(
              color: isWarning ? AppColors.warning : AppColors.deepNavy,
            ),
          ),
          Text(
            sublabel,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.small.copyWith(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}
