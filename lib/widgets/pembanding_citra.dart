import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../core/tema/tema.dart';
import '../models/hasil_analisis.dart';

enum InspectorViewMode {
  original('Citra Asli'),
  clahe('CLAHE'),
  splitSlider('Split P1'),
  binaryMask('Masker P1'),
  contourOverlay('Kontur P1');

  final String label;
  const InspectorViewMode(this.label);
}

/// Viewport pembanding tahapan PCD: Citra Asli, CLAHE (CIE Lab), Split P1, Masker P1, dan Kontur P1.
class MaskSplitInspector extends StatefulWidget {
  final SegmentationAnalysisResult analysis;
  final Uint8List? customImageBytes;
  final Uint8List? preprocessedClaheBytes;
  final Uint8List? backendMaskBytes;
  final Uint8List? contourOverlayBytes;
  final String? heroTag;

  const MaskSplitInspector({
    super.key,
    required this.analysis,
    this.customImageBytes,
    this.preprocessedClaheBytes,
    this.backendMaskBytes,
    this.contourOverlayBytes,
    this.heroTag,
  });

  @override
  State<MaskSplitInspector> createState() => _MaskSplitInspectorState();
}

class _MaskSplitInspectorState extends State<MaskSplitInspector> {
  double _splitFraction = 0.50;
  late InspectorViewMode _viewMode;

  bool get _hasClahe => widget.preprocessedClaheBytes != null;
  bool get _hasMask => widget.backendMaskBytes != null;
  bool get _hasContour => widget.contourOverlayBytes != null;

  List<InspectorViewMode> get _availableModes {
    final modes = <InspectorViewMode>[InspectorViewMode.original];
    if (_hasClahe) {
      modes.add(InspectorViewMode.clahe);
    }
    if (_hasMask) {
      modes.add(InspectorViewMode.splitSlider);
      modes.add(InspectorViewMode.binaryMask);
    }
    if (_hasContour) {
      modes.add(InspectorViewMode.contourOverlay);
    }
    return modes;
  }

  @override
  void initState() {
    super.initState();
    _viewMode = _hasMask
        ? InspectorViewMode.splitSlider
        : InspectorViewMode.original;
  }

  String _leftChipLabel() {
    switch (_viewMode) {
      case InspectorViewMode.clahe:
        return 'Praproses CLAHE (CIE Lab)';
      case InspectorViewMode.binaryMask:
        return 'Visualisasi Mask P1';
      case InspectorViewMode.contourOverlay:
        return 'Overlay Kontur P1 (CLAHE)';
      case InspectorViewMode.original:
      case InspectorViewMode.splitSlider:
        return 'Citra Asli';
    }
  }

  @override
  Widget build(BuildContext context) {
    final availableModes = _availableModes;

    final viewportCard = Container(
      height: 250,
      decoration: BoxDecoration(
        color: AppColors.deepNavy,
        borderRadius: AppRadius.cardRadius,
        border: Border.all(color: AppColors.border, width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final handleX = _splitFraction * constraints.maxWidth;
          return Stack(
            children: [
              Positioned.fill(child: _buildViewport()),

              if (_viewMode == InspectorViewMode.splitSlider && _hasMask)
                Positioned(
                  left: handleX - 18,
                  top: 0,
                  bottom: 0,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onHorizontalDragUpdate: (details) {
                      setState(() {
                        _splitFraction =
                            (_splitFraction +
                                    details.delta.dx / constraints.maxWidth)
                                .clamp(0.08, 0.92);
                      });
                    },
                    child: SizedBox(
                      width: 36,
                      child: Center(
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Container(
                              width: 2,
                              height: double.infinity,
                              color: AppColors.softBlue,
                            ),
                            Container(
                              width: 28,
                              height: 28,
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: AppColors.primaryBlue,
                                  width: 2,
                                ),
                              ),
                              child: const Icon(
                                Icons.unfold_more_rounded,
                                size: 16,
                                color: AppColors.primaryBlue,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

              // Label eksplisit citra asli vs visualisasi AI (DESIGN.md 14)
              Positioned(
                top: 10,
                left: 10,
                right: 10,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _chipLabel(_leftChipLabel()),
                    if (_viewMode == InspectorViewMode.splitSlider && _hasMask)
                      _chipLabel('Mask AI (P1)'),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.heroTag != null)
          Hero(
            tag: widget.heroTag!,
            flightShuttleBuilder: (_, _, _, _, _) => ClipRRect(
              borderRadius: AppRadius.cardRadius,
              child: Container(
                color: AppColors.deepNavy,
                alignment: Alignment.center,
                child: widget.customImageBytes != null
                    ? Image.memory(
                        widget.customImageBytes!,
                        fit: BoxFit.contain,
                      )
                    : const SizedBox.shrink(),
              ),
            ),
            child: viewportCard,
          )
        else
          viewportCard,
        if (availableModes.length > 1) ...[
          const SizedBox(height: AppSpacing.sm),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: availableModes.map((mode) {
                final selected = _viewMode == mode;
                return Padding(
                  padding: EdgeInsets.only(
                    right: mode == availableModes.last ? 0 : AppSpacing.sm,
                  ),
                  child: InkWell(
                    onTap: () => setState(() => _viewMode = mode),
                    borderRadius: AppRadius.inputRadius,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        vertical: 9,
                        horizontal: 14,
                      ),
                      decoration: BoxDecoration(
                        color: selected
                            ? AppColors.primaryBlue
                            : AppColors.blueTint,
                        borderRadius: AppRadius.inputRadius,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        mode.label,
                        style: AppTextStyles.small.copyWith(
                          color: selected
                              ? AppColors.surface
                              : AppColors.primaryBlue,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildViewport() {
    if (_viewMode == InspectorViewMode.clahe &&
        widget.preprocessedClaheBytes != null) {
      return Image.memory(widget.preprocessedClaheBytes!, fit: BoxFit.contain);
    }
    if (_viewMode == InspectorViewMode.contourOverlay &&
        widget.contourOverlayBytes != null) {
      return Image.memory(widget.contourOverlayBytes!, fit: BoxFit.contain);
    }
    if (_viewMode == InspectorViewMode.binaryMask &&
        widget.backendMaskBytes != null) {
      return Image.memory(widget.backendMaskBytes!, fit: BoxFit.contain);
    }
    if (widget.customImageBytes != null) {
      if (_viewMode == InspectorViewMode.splitSlider &&
          widget.backendMaskBytes != null) {
        return Stack(
          fit: StackFit.expand,
          children: [
            Image.memory(widget.customImageBytes!, fit: BoxFit.contain),
            ClipRect(
              clipper: _RightClipper(_splitFraction),
              child: Image.memory(
                widget.backendMaskBytes!,
                fit: BoxFit.contain,
              ),
            ),
          ],
        );
      }
      return Image.memory(widget.customImageBytes!, fit: BoxFit.contain);
    }
    return const Center(
      child: Icon(
        Icons.image_not_supported_outlined,
        size: 36,
        color: AppColors.softBlue,
      ),
    );
  }

  Widget _chipLabel(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.deepNavy.withValues(alpha: 0.78),
        borderRadius: AppRadius.circularRadius,
        border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
      ),
      child: Text(
        text,
        style: AppTextStyles.small.copyWith(
          color: AppColors.surface,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _RightClipper extends CustomClipper<Rect> {
  final double fraction;
  _RightClipper(this.fraction);

  @override
  Rect getClip(Size size) {
    final x = size.width * fraction;
    return Rect.fromLTWH(x, 0, size.width - x, size.height);
  }

  @override
  bool shouldReclip(covariant _RightClipper old) => old.fraction != fraction;
}
