import 'dart:math';

import 'package:flutter/material.dart';

import '../../../../core/astro/zodiac.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_decorations.dart';
import '../../../../core/constants/app_text_styles.dart';

/// Welcome illustration: zodiac ring around a glowing moon.
class ZodiacWheel extends StatelessWidget {
  const ZodiacWheel({super.key, this.size = 300});

  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
    image: true,
    label: 'Zodiac',
    child: SizedBox.square(
      dimension: size,
      child: CustomPaint(painter: _WheelPainter()),
    ),
  );
}

class _WheelPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    final ring = Paint()..style = PaintingStyle.stroke;

    canvas.drawCircle(
      c,
      r * 0.97,
      ring..color = AppColors.gold.withValues(alpha: 0.22),
    );
    _dashed(canvas, c, r * 0.81, AppColors.gold.withValues(alpha: 0.35));
    canvas.drawCircle(
      c,
      r * 0.65,
      ring..color = AppColors.lavender.withValues(alpha: 0.18),
    );

    for (final (i, sign) in ZodiacSign.values.indexed) {
      final a = -pi / 2 + i * pi / 6;
      final p = c + Offset(cos(a), sin(a)) * r * 0.89;
      final tp = TextPainter(
        text: TextSpan(
          text: sign.glyph,
          style: AppTextStyles.glyph(
            r * 0.11,
            color: AppColors.gold.withValues(alpha: 0.85),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, p - Offset(tp.width / 2, tp.height / 2));
    }

    final glowR = r * 0.62;
    canvas.drawCircle(
      c,
      glowR,
      Paint()
        ..shader = RadialGradient(
          colors: [
            AppColors.gold.withValues(alpha: 0.35),
            AppColors.gold.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: c, radius: glowR)),
    );
    final moonR = r * 0.39;
    canvas.drawCircle(
      c,
      moonR,
      Paint()
        ..shader = AppGradients.moon.createShader(
          Rect.fromCircle(center: c, radius: moonR),
        ),
    );
    final crater = Paint()..color = AppColors.goldDeep.withValues(alpha: 0.32);
    canvas.drawCircle(
      c + Offset(-moonR * 0.3, -moonR * 0.24),
      moonR * 0.14,
      crater,
    );
    canvas.drawCircle(
      c + Offset(moonR * 0.28, moonR * 0.31),
      moonR * 0.19,
      crater,
    );
    canvas.drawCircle(
      c + Offset(moonR * 0.17, -moonR * 0.38),
      moonR * 0.07,
      crater,
    );
  }

  void _dashed(Canvas canvas, Offset c, double radius, Color color) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    const dashes = 90;
    for (var i = 0; i < dashes; i++) {
      final a = i * 2 * pi / dashes;
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: radius),
        a,
        2 * pi / dashes * 0.3,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
