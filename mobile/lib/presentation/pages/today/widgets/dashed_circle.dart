import 'dart:math';

import 'package:flutter/widgets.dart';

/// Circle outline drawn with dashes ("today" dot on the week strip).
class DashedCircle extends StatelessWidget {
  const DashedCircle({
    required this.size,
    required this.color,
    super.key,
    this.strokeWidth = 1.5,
    this.dashes = 14,
    this.child,
  });

  final double size;
  final Color color;
  final double strokeWidth;
  final int dashes;
  final Widget? child;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _DashedCirclePainter(color, strokeWidth, dashes),
    child: SizedBox.square(
      dimension: size,
      child: Center(child: child),
    ),
  );
}

class _DashedCirclePainter extends CustomPainter {
  _DashedCirclePainter(this.color, this.strokeWidth, this.dashes);

  final Color color;
  final double strokeWidth;
  final int dashes;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(strokeWidth / 2);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    final step = 2 * pi / dashes;
    for (var i = 0; i < dashes; i++) {
      canvas.drawArc(rect, i * step, step * 0.55, false, paint);
    }
  }

  @override
  bool shouldRepaint(_DashedCirclePainter old) =>
      old.color != color || old.dashes != dashes;
}
