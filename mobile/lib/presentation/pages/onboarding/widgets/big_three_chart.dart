import 'dart:math';

import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';

/// Chart illustration on the Big 3 reveal: rings, house ticks and the
/// Sun / Moon / Rising triangle.
class BigThreeChart extends StatelessWidget {
  const BigThreeChart({
    required this.caption,
    required this.subCaption,
    super.key,
  });

  final String caption;
  final String subCaption;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 230,
    child: Stack(
      alignment: Alignment.center,
      children: [
        const Positioned.fill(child: CustomPaint(painter: _ChartPainter())),
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              caption,
              style: AppTextStyles.bodySmall.copyWith(
                fontFamily: AppTextStyles.h3.fontFamily,
                fontSize: 14,
              ),
            ),
            if (subCaption.isNotEmpty)
              Text(
                subCaption,
                style: AppTextStyles.bodySmall.copyWith(
                  fontFamily: AppTextStyles.h3.fontFamily,
                  fontSize: 13,
                ),
              ),
          ],
        ),
      ],
    ),
  );
}

class _ChartPainter extends CustomPainter {
  const _ChartPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = RadialGradient(
          colors: [
            AppColors.violet.withValues(alpha: 0.5),
            AppColors.violet.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );
    final stroke = Paint()..style = PaintingStyle.stroke;
    canvas.drawCircle(
      c,
      r * 0.94,
      stroke..color = AppColors.gold.withValues(alpha: 0.55),
    );
    canvas.drawCircle(
      c,
      r * 0.77,
      stroke..color = AppColors.gold.withValues(alpha: 0.25),
    );

    final tick = Paint()
      ..color = AppColors.lavender.withValues(alpha: 0.22)
      ..strokeWidth = 1;
    for (var i = 0; i < 8; i++) {
      final a = i * pi / 4;
      final d = Offset(cos(a), sin(a));
      canvas.drawLine(c + d * r * 0.77, c + d * r * 0.94, tick);
    }

    final sun = c + Offset(cos(-0.95), sin(-0.95)) * r * 0.72;
    final moon = c + Offset(cos(2.4), sin(2.4)) * r * 0.66;
    final rising = c + Offset(cos(0.62), sin(0.62)) * r * 0.66;
    final line = Paint()
      ..color = AppColors.gold.withValues(alpha: 0.75)
      ..strokeWidth = 1;
    canvas
      ..drawLine(sun, moon, line)
      ..drawLine(moon, rising, line)
      ..drawLine(rising, sun, line)
      ..drawCircle(sun, 9, Paint()..color = AppColors.gold)
      ..drawCircle(moon, 7, Paint()..color = AppColors.lavender)
      ..drawCircle(rising, 7, Paint()..color = AppColors.textPrimary);
    // Center disc sits above the triangle so the date stays readable.
    canvas.drawCircle(c, r * 0.4, Paint()..color = AppColors.surface1);
    canvas.drawCircle(c, r * 0.4, stroke..color = AppColors.line);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
