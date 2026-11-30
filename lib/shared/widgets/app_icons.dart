import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Jenis ikon Lucide bergaya outlined (DESIGN.md 7.5 & 8.1).
enum LucideGlyph {
  house,
  newspaper,
  plus,
  history,
  userRound,
  microscope,
  uploadCloud,
  notebookPen,
  layers,
  shieldCheck,
}

/// Widget ikon bergaya Lucide (stroke 1.85px, ujung membulat) tanpa dependensi eksternal.
class LucideIcon extends StatelessWidget {
  final LucideGlyph glyph;
  final double size;
  final Color color;
  final double strokeWidth;

  const LucideIcon(
    this.glyph, {
    super.key,
    this.size = 22,
    this.color = AppColors.textPrimary,
    this.strokeWidth = 1.9,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _LucideIconPainter(
          glyph: glyph,
          color: color,
          strokeWidth: strokeWidth,
        ),
      ),
    );
  }
}

class _LucideIconPainter extends CustomPainter {
  final LucideGlyph glyph;
  final Color color;
  final double strokeWidth;

  _LucideIconPainter({
    required this.glyph,
    required this.color,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 24.0;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    switch (glyph) {
      case LucideGlyph.house:
        final roof = Path()
          ..moveTo(3 * s, 10.5 * s)
          ..lineTo(12 * s, 3 * s)
          ..lineTo(21 * s, 10.5 * s);
        canvas.drawPath(roof, paint);
        final body = Path()
          ..moveTo(5 * s, 9.5 * s)
          ..lineTo(5 * s, 19.5 * s)
          ..quadraticBezierTo(5 * s, 21 * s, 6.5 * s, 21 * s)
          ..lineTo(17.5 * s, 21 * s)
          ..quadraticBezierTo(19 * s, 21 * s, 19 * s, 19.5 * s)
          ..lineTo(19 * s, 9.5 * s);
        canvas.drawPath(body, paint);
        final door = Path()
          ..moveTo(9.5 * s, 21 * s)
          ..lineTo(9.5 * s, 14.5 * s)
          ..quadraticBezierTo(9.5 * s, 13.5 * s, 10.5 * s, 13.5 * s)
          ..lineTo(13.5 * s, 13.5 * s)
          ..quadraticBezierTo(14.5 * s, 13.5 * s, 14.5 * s, 14.5 * s)
          ..lineTo(14.5 * s, 21 * s);
        canvas.drawPath(door, paint);
        break;

      case LucideGlyph.newspaper:
        final outer = RRect.fromRectAndRadius(
          Rect.fromLTWH(4 * s, 4 * s, 14 * s, 16 * s),
          Radius.circular(2 * s),
        );
        canvas.drawRRect(outer, paint);
        final side = Path()
          ..moveTo(18 * s, 8 * s)
          ..lineTo(20 * s, 8 * s)
          ..quadraticBezierTo(21 * s, 8 * s, 21 * s, 9 * s)
          ..lineTo(21 * s, 18 * s)
          ..quadraticBezierTo(21 * s, 20 * s, 19 * s, 20 * s)
          ..lineTo(18 * s, 20 * s);
        canvas.drawPath(side, paint);
        canvas.drawRect(Rect.fromLTWH(7.5 * s, 8 * s, 7 * s, 4 * s), paint);
        canvas.drawLine(Offset(7.5 * s, 15 * s), Offset(14.5 * s, 15 * s), paint);
        canvas.drawLine(Offset(7.5 * s, 17.5 * s), Offset(12 * s, 17.5 * s), paint);
        break;

      case LucideGlyph.plus:
        canvas.drawLine(Offset(12 * s, 5 * s), Offset(12 * s, 19 * s), paint);
        canvas.drawLine(Offset(5 * s, 12 * s), Offset(19 * s, 12 * s), paint);
        break;

      case LucideGlyph.history:
        final rect = Rect.fromCircle(
          center: Offset(12 * s, 12 * s),
          radius: 8.5 * s,
        );
        canvas.drawArc(rect, -math.pi * 0.82, math.pi * 1.72, false, paint);
        final arrow = Path()
          ..moveTo(3.5 * s, 5.5 * s)
          ..lineTo(3.5 * s, 9.8 * s)
          ..lineTo(7.8 * s, 9.8 * s);
        canvas.drawPath(arrow, paint);
        canvas.drawLine(Offset(12 * s, 7.5 * s), Offset(12 * s, 12 * s), paint);
        canvas.drawLine(Offset(12 * s, 12 * s), Offset(15.5 * s, 14 * s), paint);
        break;

      case LucideGlyph.userRound:
        canvas.drawCircle(Offset(12 * s, 8 * s), 4 * s, paint);
        final shoulders = Path()
          ..moveTo(4.5 * s, 20 * s)
          ..quadraticBezierTo(4.5 * s, 15 * s, 12 * s, 15 * s)
          ..quadraticBezierTo(19.5 * s, 15 * s, 19.5 * s, 20 * s);
        canvas.drawPath(shoulders, paint);
        break;

      case LucideGlyph.microscope:
        canvas.drawLine(Offset(6 * s, 20 * s), Offset(18 * s, 20 * s), paint);
        canvas.drawLine(Offset(8 * s, 16 * s), Offset(14 * s, 16 * s), paint);
        canvas.drawLine(Offset(10 * s, 4 * s), Offset(13 * s, 4 * s), paint);
        canvas.drawLine(Offset(11.5 * s, 4 * s), Offset(9.5 * s, 12 * s), paint);
        canvas.drawLine(Offset(13 * s, 6.5 * s), Offset(11 * s, 13 * s), paint);
        final arm = Path()
          ..moveTo(13.5 * s, 8 * s)
          ..quadraticBezierTo(18 * s, 10 * s, 17 * s, 15.5 * s)
          ..quadraticBezierTo(16.5 * s, 19.5 * s, 12 * s, 20 * s);
        canvas.drawPath(arm, paint);
        break;

      case LucideGlyph.uploadCloud:
        final cloud = Path()
          ..moveTo(7 * s, 17 * s)
          ..lineTo(6.5 * s, 17 * s)
          ..quadraticBezierTo(3 * s, 17 * s, 3 * s, 13.5 * s)
          ..quadraticBezierTo(3 * s, 10.5 * s, 6 * s, 10 * s)
          ..quadraticBezierTo(7 * s, 5.5 * s, 12 * s, 5.5 * s)
          ..quadraticBezierTo(16.5 * s, 5.5 * s, 17.5 * s, 9.5 * s)
          ..quadraticBezierTo(21 * s, 9.8 * s, 21 * s, 13.2 * s)
          ..quadraticBezierTo(21 * s, 17 * s, 17.5 * s, 17 * s)
          ..lineTo(17 * s, 17 * s);
        canvas.drawPath(cloud, paint);
        canvas.drawLine(Offset(12 * s, 20 * s), Offset(12 * s, 12 * s), paint);
        final tip = Path()
          ..moveTo(9 * s, 14.5 * s)
          ..lineTo(12 * s, 11.5 * s)
          ..lineTo(15 * s, 14.5 * s);
        canvas.drawPath(tip, paint);
        break;

      case LucideGlyph.notebookPen:
        final book = RRect.fromRectAndRadius(
          Rect.fromLTWH(5 * s, 3.5 * s, 14 * s, 17 * s),
          Radius.circular(2.2 * s),
        );
        canvas.drawRRect(book, paint);
        canvas.drawLine(Offset(3 * s, 7.5 * s), Offset(6 * s, 7.5 * s), paint);
        canvas.drawLine(Offset(3 * s, 12 * s), Offset(6 * s, 12 * s), paint);
        canvas.drawLine(Offset(3 * s, 16.5 * s), Offset(6 * s, 16.5 * s), paint);
        canvas.drawLine(Offset(9 * s, 9 * s), Offset(15.5 * s, 9 * s), paint);
        canvas.drawLine(Offset(9 * s, 13 * s), Offset(15.5 * s, 13 * s), paint);
        canvas.drawLine(Offset(9 * s, 16.5 * s), Offset(13 * s, 16.5 * s), paint);
        break;

      case LucideGlyph.layers:
        final top = Path()
          ..moveTo(12 * s, 3.5 * s)
          ..lineTo(20.5 * s, 8 * s)
          ..lineTo(12 * s, 12.5 * s)
          ..lineTo(3.5 * s, 8 * s)
          ..close();
        canvas.drawPath(top, paint);
        final mid = Path()
          ..moveTo(3.5 * s, 12.5 * s)
          ..lineTo(12 * s, 17 * s)
          ..lineTo(20.5 * s, 12.5 * s);
        canvas.drawPath(mid, paint);
        final bot = Path()
          ..moveTo(3.5 * s, 16.5 * s)
          ..lineTo(12 * s, 21 * s)
          ..lineTo(20.5 * s, 16.5 * s);
        canvas.drawPath(bot, paint);
        break;

      case LucideGlyph.shieldCheck:
        final shield = Path()
          ..moveTo(12 * s, 3 * s)
          ..lineTo(19.5 * s, 6 * s)
          ..lineTo(19.5 * s, 11.5 * s)
          ..quadraticBezierTo(19.5 * s, 17.5 * s, 12 * s, 21 * s)
          ..quadraticBezierTo(4.5 * s, 17.5 * s, 4.5 * s, 11.5 * s)
          ..lineTo(4.5 * s, 6 * s)
          ..close();
        canvas.drawPath(shield, paint);
        final check = Path()
          ..moveTo(8.5 * s, 12 * s)
          ..lineTo(11 * s, 14.5 * s)
          ..lineTo(15.8 * s, 9.5 * s);
        canvas.drawPath(check, paint);
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _LucideIconPainter old) =>
      old.glyph != glyph ||
      old.color != color ||
      old.strokeWidth != strokeWidth;
}

/// Ilustrasi line-art medis modern ala referensi CareSync dalam palet Clinical Blue.
enum ClinicalArtType {
  doctorLogin,
  microscopeScan,
  cellAnalysis,
  medicalShield,
  labReport,
}

class ClinicalIllustration extends StatelessWidget {
  final ClinicalArtType type;
  final double width;
  final double height;

  const ClinicalIllustration({
    super.key,
    required this.type,
    this.width = 180,
    this.height = 136,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: CustomPaint(painter: _ClinicalArtPainter(type: type)),
    );
  }
}

class _ClinicalArtPainter extends CustomPainter {
  final ClinicalArtType type;
  _ClinicalArtPainter({required this.type});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final unit = math.min(size.width, size.height) / 140.0;

    final tintFill = Paint()..color = AppColors.blueTint;
    final softFill = Paint()..color = AppColors.softBlue.withValues(alpha: 0.35);
    final whiteFill = Paint()..color = AppColors.surface;
    final navyStroke = Paint()
      ..color = AppColors.deepNavy
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2 * unit
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final primaryStroke = Paint()
      ..color = AppColors.primaryBlue
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2 * unit
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final primaryFill = Paint()..color = AppColors.primaryBlue;

    // Soft circular background blob (CareSync clinical aesthetic)
    canvas.drawCircle(Offset(cx, cy + 4 * unit), 54 * unit, tintFill);

    switch (type) {
      case ClinicalArtType.doctorLogin:
        // Medical speech badge on left (mirroring CareSync Login illustration!)
        final badgeRect = RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(cx - 46 * unit, cy - 28 * unit),
            width: 44 * unit,
            height: 32 * unit,
          ),
          Radius.circular(8 * unit),
        );
        canvas.drawRRect(badgeRect, whiteFill);
        canvas.drawRRect(badgeRect, navyStroke);
        // Clinical plus inside badge
        canvas.drawLine(
          Offset(cx - 46 * unit, cy - 35 * unit),
          Offset(cx - 46 * unit, cy - 21 * unit),
          primaryStroke,
        );
        canvas.drawLine(
          Offset(cx - 53 * unit, cy - 28 * unit),
          Offset(cx - 39 * unit, cy - 28 * unit),
          primaryStroke,
        );

        // Lab coat shoulders
        final coat = Path()
          ..moveTo(cx - 26 * unit, cy + 48 * unit)
          ..quadraticBezierTo(cx - 24 * unit, cy + 16 * unit, cx + 6 * unit, cy + 16 * unit)
          ..quadraticBezierTo(cx + 36 * unit, cy + 16 * unit, cx + 38 * unit, cy + 48 * unit)
          ..close();
        canvas.drawPath(coat, whiteFill);
        canvas.drawPath(coat, navyStroke);

        // V collar + shirt tint
        final collar = Path()
          ..moveTo(cx - 4 * unit, cy + 16 * unit)
          ..lineTo(cx + 6 * unit, cy + 36 * unit)
          ..lineTo(cx + 16 * unit, cy + 16 * unit);
        canvas.drawPath(collar, softFill);
        canvas.drawPath(collar, primaryStroke);

        // Head
        canvas.drawCircle(Offset(cx + 6 * unit, cy - 10 * unit), 20 * unit, whiteFill);
        canvas.drawCircle(Offset(cx + 6 * unit, cy - 10 * unit), 20 * unit, navyStroke);

        // Hair arc
        final hair = Path()
          ..moveTo(cx - 12 * unit, cy - 16 * unit)
          ..quadraticBezierTo(cx + 6 * unit, cy - 36 * unit, cx + 25 * unit, cy - 16 * unit)
          ..quadraticBezierTo(cx + 10 * unit, cy - 22 * unit, cx - 12 * unit, cy - 16 * unit);
        canvas.drawPath(hair, softFill);
        canvas.drawPath(hair, navyStroke);

        // Friendly smile & eyes
        canvas.drawCircle(Offset(cx, cy - 11 * unit), 1.8 * unit, primaryFill);
        canvas.drawCircle(Offset(cx + 12 * unit, cy - 11 * unit), 1.8 * unit, primaryFill);
        final smile = Path()
          ..moveTo(cx + 1 * unit, cy - 3 * unit)
          ..quadraticBezierTo(cx + 6 * unit, cy + 2 * unit, cx + 11 * unit, cy - 3 * unit);
        canvas.drawPath(smile, navyStroke);

        // Stethoscope loop
        final steth = Path()
          ..moveTo(cx - 8 * unit, cy + 17 * unit)
          ..quadraticBezierTo(cx - 12 * unit, cy + 38 * unit, cx - 2 * unit, cy + 38 * unit);
        canvas.drawPath(steth, primaryStroke);
        canvas.drawCircle(Offset(cx + 22 * unit, cy + 34 * unit), 5 * unit, whiteFill);
        canvas.drawCircle(Offset(cx + 22 * unit, cy + 34 * unit), 5 * unit, primaryStroke);

        // Baseline floor
        canvas.drawLine(
          Offset(cx - 64 * unit, cy + 48 * unit),
          Offset(cx + 64 * unit, cy + 48 * unit),
          navyStroke,
        );
        break;

      case ClinicalArtType.microscopeScan:
        // Microscope base
        final base = RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(cx, cy + 40 * unit),
            width: 72 * unit,
            height: 12 * unit,
          ),
          Radius.circular(6 * unit),
        );
        canvas.drawRRect(base, whiteFill);
        canvas.drawRRect(base, navyStroke);

        // Stage slide
        canvas.drawLine(
          Offset(cx - 28 * unit, cy + 16 * unit),
          Offset(cx + 14 * unit, cy + 16 * unit),
          navyStroke,
        );
        // Blood slide highlight
        final slide = RRect.fromRectAndRadius(
          Rect.fromLTWH(cx - 22 * unit, cy + 10 * unit, 28 * unit, 5 * unit),
          Radius.circular(2 * unit),
        );
        canvas.drawRRect(slide, primaryFill);

        // Curved arm
        final arm = Path()
          ..moveTo(cx + 4 * unit, cy - 24 * unit)
          ..quadraticBezierTo(cx + 36 * unit, cy - 10 * unit, cx + 26 * unit, cy + 34 * unit);
        canvas.drawPath(arm, navyStroke);

        // Optical tube (tilted)
        canvas.save();
        canvas.translate(cx - 6 * unit, cy - 14 * unit);
        canvas.rotate(0.28);
        final tube = RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: 16 * unit, height: 48 * unit),
          Radius.circular(4 * unit),
        );
        canvas.drawRRect(tube, whiteFill);
        canvas.drawRRect(tube, navyStroke);
        canvas.drawRect(
          Rect.fromLTWH(-6 * unit, -28 * unit, 12 * unit, 6 * unit),
          primaryFill,
        );
        canvas.restore();

        // Focus dial
        canvas.drawCircle(Offset(cx + 22 * unit, cy + 2 * unit), 7 * unit, whiteFill);
        canvas.drawCircle(Offset(cx + 22 * unit, cy + 2 * unit), 7 * unit, primaryStroke);
        break;

      case ClinicalArtType.cellAnalysis:
        // Magnified erythrocyte viewport
        canvas.drawCircle(Offset(cx, cy), 40 * unit, whiteFill);
        canvas.drawCircle(Offset(cx, cy), 40 * unit, primaryStroke);
        // Inner cells
        canvas.drawCircle(Offset(cx - 12 * unit, cy - 8 * unit), 14 * unit, softFill);
        canvas.drawCircle(Offset(cx - 12 * unit, cy - 8 * unit), 14 * unit, navyStroke);
        canvas.drawCircle(Offset(cx - 12 * unit, cy - 8 * unit), 5 * unit, primaryStroke);

        canvas.drawCircle(Offset(cx + 15 * unit, cy + 10 * unit), 11 * unit, softFill);
        canvas.drawCircle(Offset(cx + 15 * unit, cy + 10 * unit), 11 * unit, navyStroke);

        // Scanning corner brackets
        const r = 46.0;
        for (final dx in [-1.0, 1.0]) {
          for (final dy in [-1.0, 1.0]) {
            final p = Path()
              ..moveTo(cx + dx * r * unit, cy + dy * (r - 12) * unit)
              ..lineTo(cx + dx * r * unit, cy + dy * r * unit)
              ..lineTo(cx + dx * (r - 12) * unit, cy + dy * r * unit);
            canvas.drawPath(p, primaryStroke);
          }
        }
        break;

      case ClinicalArtType.medicalShield:
        final shield = Path()
          ..moveTo(cx, cy - 42 * unit)
          ..lineTo(cx + 36 * unit, cy - 26 * unit)
          ..lineTo(cx + 36 * unit, cy + 4 * unit)
          ..quadraticBezierTo(cx + 36 * unit, cy + 34 * unit, cx, cy + 46 * unit)
          ..quadraticBezierTo(cx - 36 * unit, cy + 34 * unit, cx - 36 * unit, cy + 4 * unit)
          ..lineTo(cx - 36 * unit, cy - 26 * unit)
          ..close();
        canvas.drawPath(shield, whiteFill);
        canvas.drawPath(shield, navyStroke);

        // Inner check & clinical cross accent
        canvas.drawCircle(Offset(cx, cy), 18 * unit, softFill);
        final check = Path()
          ..moveTo(cx - 9 * unit, cy + 1 * unit)
          ..lineTo(cx - 2 * unit, cy + 8 * unit)
          ..lineTo(cx + 10 * unit, cy - 6 * unit);
        canvas.drawPath(check, primaryStroke);
        break;

      case ClinicalArtType.labReport:
        // Document sheet (mirroring CareSync Lab Tests & Reports icon!)
        final doc = RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(cx + 4 * unit, cy - 2 * unit),
            width: 52 * unit,
            height: 66 * unit,
          ),
          Radius.circular(8 * unit),
        );
        canvas.drawRRect(doc, whiteFill);
        canvas.drawRRect(doc, navyStroke);

        for (var i = 0; i < 4; i++) {
          final y = cy - 18 * unit + i * 11 * unit;
          canvas.drawLine(
            Offset(cx - 10 * unit, y),
            Offset(cx + (i == 3 ? 6 : 18) * unit, y),
            i == 0 ? primaryStroke : navyStroke,
          );
        }

        // Overlapping plus badge bottom-left
        canvas.drawCircle(Offset(cx - 22 * unit, cy + 22 * unit), 16 * unit, whiteFill);
        canvas.drawCircle(Offset(cx - 22 * unit, cy + 22 * unit), 16 * unit, primaryStroke);
        canvas.drawLine(
          Offset(cx - 22 * unit, cy + 15 * unit),
          Offset(cx - 22 * unit, cy + 29 * unit),
          primaryStroke,
        );
        canvas.drawLine(
          Offset(cx - 29 * unit, cy + 22 * unit),
          Offset(cx - 15 * unit, cy + 22 * unit),
          primaryStroke,
        );
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _ClinicalArtPainter old) => old.type != type;
}
