import 'dart:math';

import 'package:flutter/material.dart';

import '../../../core/astro/moon_calculator.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_decorations.dart';

/// Moon drawn with its real illuminated fraction for [date].
class MoonPhaseIcon extends StatelessWidget {
  const MoonPhaseIcon({
    required this.date,
    super.key,
    this.size = 16,
    this.glow = false,
    this.shadowColor = AppColors.surface2,
    this.realistic = false,
  }) : illumination = null,
       waxing = null;

  /// Use explicit values instead of a date (calendar cells, previews).
  const MoonPhaseIcon.fromValues({
    required double this.illumination,
    required bool this.waxing,
    super.key,
    this.size = 16,
    this.glow = false,
    this.shadowColor = AppColors.surface2,
    this.realistic = false,
  }) : date = null;

  final DateTime? date;
  final double size;
  final bool glow;
  final Color shadowColor;

  /// Gradient + craters for hero illustrations.
  final bool realistic;
  final double? illumination;
  final bool? waxing;

  @override
  Widget build(BuildContext context) {
    final utc = (date ?? DateTime.now()).toUtc();
    final f = illumination ?? MoonCalculator.illumination(utc);
    final isWaxing = waxing ?? MoonCalculator.isWaxing(utc);
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(
          painter: _MoonPainter(f, isWaxing, glow, shadowColor, realistic),
        ),
      ),
    );
  }
}

class _MoonPainter extends CustomPainter {
  _MoonPainter(this.f, this.waxing, this.glow, this.shadow, this.realistic);

  final double f;
  final bool waxing;
  final bool glow;
  final Color shadow;
  final bool realistic;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2 * (glow ? 0.72 : 1);
    final disc = Rect.fromCircle(center: c, radius: r);

    if (glow) {
      canvas.drawCircle(
        c,
        size.width / 2,
        Paint()
          ..shader = RadialGradient(
            colors: [
              AppColors.gold.withValues(alpha: 0.3 * max(f, 0.3)),
              AppColors.gold.withValues(alpha: 0),
            ],
          ).createShader(Rect.fromCircle(center: c, radius: size.width / 2)),
      );
    }

    final lit = Paint();
    if (realistic) {
      lit.shader = AppGradients.moon.createShader(disc);
    } else {
      lit.color = AppColors.gold;
    }
    canvas.drawCircle(c, r, lit);

    if (realistic) {
      final crater = Paint()..color = AppColors.goldDeep.withValues(alpha: 0.3);
      canvas
        ..drawCircle(c + Offset(-r * 0.3, -r * 0.25), r * 0.14, crater)
        ..drawCircle(c + Offset(r * 0.25, r * 0.3), r * 0.2, crater);
    }

    if (f >= 0.985) return;
    // Terminator: half-disc of shadow + an ellipse that grows/shrinks.
    final shadowPaint = Paint()
      ..color = shadow.withValues(alpha: realistic ? 0.93 : 1);
    final path = Path();
    final k = 1 - 2 * f; // 1 = new, 0 = quarter, -1 = full
    final darkLeft = waxing;
    path.addArc(disc, darkLeft ? pi / 2 : -pi / 2, pi);
    final ellipse = Rect.fromCenter(
      center: c,
      width: 2 * r * k.abs(),
      height: 2 * r,
    );
    final ellipsePath = Path()..addOval(ellipse);
    final combined = k > 0
        ? Path.combine(PathOperation.union, path, ellipsePath)
        : Path.combine(PathOperation.difference, path, ellipsePath);
    canvas.save();
    canvas.clipPath(Path()..addOval(disc));
    canvas.drawPath(combined, shadowPaint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_MoonPainter old) => old.f != f || old.waxing != waxing;
}
