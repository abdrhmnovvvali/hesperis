import 'dart:math';

import 'package:flutter/material.dart';

import '../../../../../core/astro/cosmos/natal_chart.dart';
import '../../../../../core/astro/cosmos/planets.dart';
import '../../../../../core/astro/zodiac.dart';
import '../../../../../core/constants/app_colors.dart';
import '../../../../../core/constants/app_text_styles.dart';

/// Natal chart wheel: 12 sign segments with glyphs, planet glyph dots and
/// aspect lines (green harmonious, red challenging, lavender conjunction).
/// The zodiac runs counter-clockwise with the ascendant on the left (0°
/// Aries when the chart has no ascendant); house cusps are drawn when the
/// server chart has them.
class NatalWheel extends StatelessWidget {
  const NatalWheel({
    required this.chart,
    required this.semanticLabel,
    super.key,
    this.size = 300,
  });

  final NatalChart chart;
  final String semanticLabel;
  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
    image: true,
    label: semanticLabel,
    child: SizedBox.square(
      dimension: size,
      child: CustomPaint(painter: _WheelPainter(chart)),
    ),
  );
}

/// Color of an aspect line by type.
Color aspectColor(AspectType type) => type.harmonious
    ? AppColors.success
    : type.challenging
    ? AppColors.error
    : AppColors.lavender;

Color planetColor(Planet p) => switch (p) {
  Planet.sun => AppColors.gold,
  Planet.moon => AppColors.lavender,
  Planet.uranus || Planet.neptune || Planet.pluto => AppColors.textSecondary,
  _ => AppColors.textPrimary,
};

class _WheelPainter extends CustomPainter {
  _WheelPainter(this.chart);

  final NatalChart chart;

  static const _maxAspectLines = 8;

  /// Longitude shown on the left (ascendant, else 0° Aries).
  double get _left => chart.ascendant?.longitude ?? 0;

  /// Screen point for an ecliptic longitude: [_left] on the left,
  /// counter-clockwise.
  Offset _pt(Offset c, double deg, double r) {
    final a = pi - (deg - _left) * pi / 180;
    return c + Offset(cos(a), sin(a)) * r;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 300;
    final c = size.center(Offset.zero);
    final outer = 150 * s;
    final ring = 120 * s;
    final inner = 66 * s;

    canvas.drawCircle(
      c,
      outer,
      Paint()
        ..shader = RadialGradient(
          colors: [
            AppColors.violet.withValues(alpha: 0.25),
            AppColors.bgBase.withValues(alpha: 0),
          ],
          stops: const [0, 0.7],
        ).createShader(Rect.fromCircle(center: c, radius: outer)),
    );
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    canvas
      ..drawCircle(
        c,
        outer - 0.5,
        stroke..color = AppColors.gold.withValues(alpha: 0.55),
      )
      ..drawCircle(
        c,
        ring,
        stroke..color = AppColors.gold.withValues(alpha: 0.3),
      );

    // Sign boundaries.
    final tick = Paint()
      ..color = AppColors.gold.withValues(alpha: 0.3)
      ..strokeWidth = 1;
    for (var i = 0; i < 12; i++) {
      canvas.drawLine(_pt(c, i * 30.0, ring), _pt(c, i * 30.0, outer), tick);
    }
    // Inner degree ticks every 10°.
    final minor = Paint()
      ..color = AppColors.gold.withValues(alpha: 0.18)
      ..strokeWidth = 1;
    for (var d = 0; d < 360; d += 10) {
      if (d % 30 == 0) continue;
      canvas.drawLine(
        _pt(c, d.toDouble(), ring),
        _pt(c, d.toDouble(), ring - 4 * s),
        minor,
      );
    }

    // Sign glyphs.
    for (final sign in ZodiacSign.values) {
      _text(
        canvas,
        sign.glyph,
        _pt(c, sign.index * 30 + 15, 135 * s),
        AppTextStyles.glyph(
          14 * s,
          color: AppColors.gold.withValues(alpha: 0.85),
        ),
      );
    }

    // House cusps (ascendant and midheaven stronger).
    final houses = chart.houses;
    if (houses != null) {
      final cusp = Paint()
        ..color = AppColors.lavender.withValues(alpha: 0.22)
        ..strokeWidth = 1;
      for (final h in houses) {
        canvas.drawLine(
          _pt(c, h.longitude, inner),
          _pt(c, h.longitude, ring),
          cusp,
        );
      }
      final angle = Paint()
        ..color = AppColors.gold.withValues(alpha: 0.7)
        ..strokeWidth = 1.2;
      for (final p in [chart.ascendant, chart.midheaven]) {
        if (p == null) continue;
        canvas.drawLine(
          _pt(c, p.longitude, inner),
          _pt(c, p.longitude, outer),
          angle,
        );
      }
    }

    // Inner disc.
    canvas
      ..drawCircle(
        c,
        inner,
        Paint()..color = AppColors.surface1.withValues(alpha: 0.9),
      )
      ..drawCircle(c, inner, stroke..color = AppColors.line);

    // Planet dot positions, staggered when bodies are close together.
    final dots = <Planet, Offset>{};
    final levels = [92 * s, 106 * s, 78 * s];
    final placed = <(double, int)>[];
    final sorted = [...chart.positions]
      ..sort((a, b) => a.longitude.compareTo(b.longitude));
    for (final p in sorted) {
      var level = 0;
      for (var l = 0; l < levels.length; l++) {
        final clash = placed.any((e) {
          final d = (e.$1 - p.longitude).abs() % 360;
          return e.$2 == l && min(d, 360 - d) < 11;
        });
        if (!clash) {
          level = l;
          break;
        }
        level = l;
      }
      placed.add((p.longitude, level));
      dots[p.planet] = _pt(c, p.longitude, levels[level]);
    }

    // Aspect lines (tightest first, conjunctions skipped: they overlap).
    final lines = chart.aspects
        .where((a) => a.type != AspectType.conjunction)
        .take(_maxAspectLines);
    for (final a in lines) {
      canvas.drawLine(
        dots[a.a]!,
        dots[a.b]!,
        Paint()
          ..color = aspectColor(a.type).withValues(alpha: 0.6)
          ..strokeWidth = 1,
      );
    }

    // Planet dots.
    for (final p in chart.positions) {
      final o = dots[p.planet]!;
      final color = planetColor(p.planet);
      canvas
        ..drawCircle(o, 10 * s, Paint()..color = AppColors.bgBase)
        ..drawCircle(
          o,
          10 * s,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1
            ..color = color,
        );
      _text(
        canvas,
        p.planet.glyph,
        o,
        AppTextStyles.glyph(12 * s, color: color),
      );
    }
  }

  void _text(Canvas canvas, String text, Offset center, TextStyle style) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  bool shouldRepaint(_WheelPainter old) => old.chart != chart;
}
