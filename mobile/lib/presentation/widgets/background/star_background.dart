import 'dart:math';

import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';

enum StarGlow { top, center, bottom, none }

/// Night-sky background (StarBg in the design): seeded stars + soft nebula.
class StarBackground extends StatelessWidget {
  const StarBackground({
    super.key,
    this.glow = StarGlow.top,
    this.density = 56,
    this.color = AppColors.bgBase,
  });

  final StarGlow glow;
  final int density;
  final Color color;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: RepaintBoundary(
      child: CustomPaint(
        painter: _StarPainter(glow: glow, density: density, base: color),
        size: Size.infinite,
      ),
    ),
  );
}

class _StarPainter extends CustomPainter {
  _StarPainter({required this.glow, required this.density, required this.base});

  final StarGlow glow;
  final int density;
  final Color base;

  static const _starColors = [
    AppColors.textPrimary,
    AppColors.textPrimary,
    AppColors.lavender,
    AppColors.gold,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = base);

    final anchors = switch (glow) {
      StarGlow.top => (const Offset(0.5, -0.1), const Offset(0.9, 0.15)),
      StarGlow.center => (const Offset(0.5, 0.4), const Offset(0.1, 0.7)),
      StarGlow.bottom => (const Offset(0.5, 1.1), const Offset(0.1, 0.85)),
      StarGlow.none => null,
    };
    if (anchors != null) {
      _glow(
        canvas,
        size,
        anchors.$1,
        420,
        AppColors.violet.withValues(alpha: 0.32),
      );
      _glow(
        canvas,
        size,
        anchors.$2,
        260,
        AppColors.gold.withValues(alpha: 0.10),
      );
    }

    final rnd = Random(7);
    final scaledCount = (density * size.width * size.height / (390 * 844))
        .round();
    for (var i = 0; i < scaledCount; i++) {
      final pos = Offset(
        rnd.nextDouble() * size.width,
        rnd.nextDouble() * size.height,
      );
      final big = rnd.nextDouble() > 0.9;
      final radius = big ? 1.5 : (rnd.nextDouble() > 0.6 ? 1.0 : 0.5);
      final color = _starColors[rnd.nextInt(_starColors.length)].withValues(
        alpha: 0.25 + rnd.nextDouble() * 0.6,
      );
      if (big) {
        canvas.drawCircle(
          pos,
          4,
          Paint()
            ..color = color.withValues(alpha: 0.35)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
        );
      }
      canvas.drawCircle(pos, radius, Paint()..color = color);
    }
  }

  void _glow(Canvas canvas, Size size, Offset rel, double radius, Color color) {
    final center = Offset(rel.dx * size.width, rel.dy * size.height);
    final shader = RadialGradient(colors: [color, color.withValues(alpha: 0)])
        .createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawCircle(center, radius, Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(_StarPainter old) =>
      old.glow != glow || old.density != density || old.base != base;
}
