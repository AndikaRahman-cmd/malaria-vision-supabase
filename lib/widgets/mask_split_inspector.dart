import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../models/segmentation_result.dart';

enum InspectorViewMode {
  original('Citra Asli'),
  splitSlider('Split P1'),
  binaryMask('Masker P1'),
  contourOverlay('Kontur P1');

  final String label;
  const InspectorViewMode(this.label);
}

/// Viewport pembanding Citra Asli vs Visualisasi Mask & Kontur P1 (DESIGN.md 14).
/// Tidak memodifikasi citra asli tanpa label yang jelas.
class MaskSplitInspector extends StatefulWidget {
  final SegmentationAnalysisResult analysis;
  final Uint8List? customImageBytes;
  final Uint8List? backendMaskBytes;
  final Uint8List? contourOverlayBytes;

  const MaskSplitInspector({
    super.key,
    required this.analysis,
    this.customImageBytes,
    this.backendMaskBytes,
    this.contourOverlayBytes,
  });

  @override
  State<MaskSplitInspector> createState() => _MaskSplitInspectorState();
}

class _MaskSplitInspectorState extends State<MaskSplitInspector> {
  double _splitFraction = 0.50;
  late InspectorViewMode _viewMode;

  bool get _hasMask =>
      widget.backendMaskBytes != null || widget.customImageBytes == null;

  bool get _hasContour => widget.contourOverlayBytes != null;

  List<InspectorViewMode> get _availableModes {
    final modes = <InspectorViewMode>[InspectorViewMode.original];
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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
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
                  Positioned.fill(child: _buildViewport(constraints)),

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
                        if (_viewMode == InspectorViewMode.splitSlider &&
                            _hasMask)
                          _chipLabel('Mask AI (P1)'),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
        if (availableModes.length > 1) ...[
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: availableModes.map((mode) {
              final selected = _viewMode == mode;
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(
                    right: mode == availableModes.last ? 0 : AppSpacing.xs + 2,
                  ),
                  child: InkWell(
                    onTap: () => setState(() => _viewMode = mode),
                    borderRadius: AppRadius.inputRadius,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        vertical: 9,
                        horizontal: 4,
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
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.small.copyWith(
                          color: selected
                              ? AppColors.surface
                              : AppColors.primaryBlue,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ],
    );
  }

  Widget _buildViewport(BoxConstraints constraints) {
    if (widget.customImageBytes != null) {
      if (_viewMode == InspectorViewMode.contourOverlay &&
          widget.contourOverlayBytes != null) {
        return Image.memory(widget.contourOverlayBytes!, fit: BoxFit.contain);
      }
      if (_viewMode == InspectorViewMode.original ||
          widget.backendMaskBytes == null) {
        return Image.memory(widget.customImageBytes!, fit: BoxFit.contain);
      }
      if (_viewMode == InspectorViewMode.binaryMask) {
        return Image.memory(widget.backendMaskBytes!, fit: BoxFit.contain);
      }
      return Stack(
        fit: StackFit.expand,
        children: [
          Image.memory(widget.customImageBytes!, fit: BoxFit.contain),
          ClipRect(
            clipper: _RightClipper(_splitFraction),
            child: Image.memory(widget.backendMaskBytes!, fit: BoxFit.contain),
          ),
        ],
      );
    }

    // Ilustrasi simulasi spesimen preset (diberi label simulasi secara jelas di layar)
    return CustomPaint(
      size: Size(constraints.maxWidth, constraints.maxHeight),
      painter: _SimulatedCellPainter(
        splitFraction: _viewMode == InspectorViewMode.splitSlider
            ? _splitFraction
            : (_viewMode == InspectorViewMode.original ? 1.0 : 0.0),
        isParasitized: widget.analysis.predictedClass.isInfected,
        method: widget.analysis.method,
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

class _SimulatedCellPainter extends CustomPainter {
  final double splitFraction;
  final bool isParasitized;
  final SegmentationMethod method;

  _SimulatedCellPainter({
    required this.splitFraction,
    required this.isParasitized,
    required this.method,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;

    void drawOriginal() {
      canvas.drawRect(
        Rect.fromLTWH(0, 0, size.width, size.height),
        Paint()..color = const Color(0xFF15263A),
      );
      final cellGrad = const RadialGradient(
        colors: [Color(0xFFF3B4C2), Color(0xFFD66A82), Color(0xFF9C3E55)],
        stops: [0.25, 0.72, 1.0],
      ).createShader(Rect.fromCircle(center: Offset(cx, cy), radius: 58));
      canvas.drawCircle(Offset(cx, cy), 58, Paint()..shader = cellGrad);
      canvas.drawCircle(
        Offset(cx, cy),
        28,
        Paint()..color = const Color(0xFFFDE2E8).withValues(alpha: 0.35),
      );

      if (isParasitized) {
        final rx = cx - 14;
        final ry = cy - 10;
        canvas.drawCircle(
          Offset(rx, ry),
          11,
          Paint()
            ..color = const Color(0xFF3E3B8C)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3.8,
        );
        canvas.drawCircle(
          Offset(rx + 8, ry - 5),
          4.4,
          Paint()..color = const Color(0xFF7B1F43),
        );
      }
    }

    void drawMask() {
      canvas.drawRect(
        Rect.fromLTWH(0, 0, size.width, size.height),
        Paint()..color = const Color(0xFF0D1B2A),
      );
      canvas.drawCircle(
        Offset(cx, cy),
        58,
        Paint()
          ..color = AppColors.softBlue.withValues(alpha: 0.45)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
      if (isParasitized) {
        final rx = cx - 14;
        final ry = cy - 10;
        canvas.drawCircle(
          Offset(rx, ry),
          11,
          Paint()..color = AppColors.softBlue,
        );
        canvas.drawCircle(
          Offset(rx + 8, ry - 5),
          4.5,
          Paint()..color = AppColors.danger,
        );
      }
    }

    if (splitFraction >= 0.99) {
      drawOriginal();
      return;
    }
    if (splitFraction <= 0.01) {
      drawMask();
      return;
    }

    drawOriginal();
    canvas.save();
    canvas.clipRect(
      Rect.fromLTWH(
        splitFraction * size.width,
        0,
        size.width * (1 - splitFraction),
        size.height,
      ),
    );
    drawMask();
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SimulatedCellPainter old) =>
      old.splitFraction != splitFraction ||
      old.isParasitized != isParasitized ||
      old.method != method;
}
