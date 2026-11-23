import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_decorations.dart';
import '../../../../core/constants/app_durations.dart';

/// 13 face-down cards on an arc (SpreadDraw design). Picked cards lift,
/// glow and fade; tap again to put one back.
class CardFan extends StatelessWidget {
  const CardFan({
    required this.count,
    required this.picked,
    required this.onToggle,
    required this.cardLabel,
    required this.groupLabel,
    super.key,
  });

  final int count;
  final List<int> picked;
  final ValueChanged<int> onToggle;
  final String Function(int index) cardLabel;
  final String groupLabel;

  // Design canvas: 350 px wide, 230 px high, 62×102 cards.
  static const _designWidth = 350.0;
  static const _designHeight = 230.0;
  static const _cardW = 62.0;
  static const _cardH = 102.0;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: groupLabel,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final scale = math.min(1.0, constraints.maxWidth / _designWidth);
          final offsetX = (constraints.maxWidth - _designWidth * scale) / 2;
          return SizedBox(
            height: _designHeight * scale,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                for (var i = 0; i < count; i++)
                  _card(i, scale: scale, offsetX: offsetX),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _card(int i, {required double scale, required double offsetX}) {
    final t = i / (count - 1) - 0.5;
    final angle = t * 70 * math.pi / 180;
    final x = 175 + t * 270 - 30;
    final y = 40 + t.abs() * t.abs() * 160;
    final on = picked.contains(i);

    return AnimatedPositioned(
      key: ValueKey(i),
      duration: AppDurations.ms300,
      curve: Curves.easeOutCubic,
      left: offsetX + x * scale,
      top: (on ? y - 26 : y) * scale,
      width: _cardW * scale,
      height: _cardH * scale,
      child: Transform.rotate(
        angle: angle,
        // transform-origin: 50% 120%
        alignment: const Alignment(0, 1.4),
        child: Semantics(
          button: true,
          toggled: on,
          label: cardLabel(i),
          excludeSemantics: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => onToggle(i),
            child: AnimatedOpacity(
              duration: AppDurations.ms300,
              opacity: on ? 0.35 : 1,
              child: AnimatedContainer(
                duration: AppDurations.ms300,
                padding: EdgeInsets.all(5 * scale),
                decoration: BoxDecoration(
                  gradient: AppGradients.tarotCard,
                  borderRadius: BorderRadius.circular(9 * scale),
                  border: Border.all(
                    color: on ? AppColors.gold : AppColors.lineStrong,
                    width: on ? 1.5 : 1,
                  ),
                  boxShadow: on
                      ? [
                          BoxShadow(
                            color: AppColors.gold.withValues(alpha: 0.45),
                            blurRadius: 22,
                          ),
                        ]
                      : [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.4),
                            blurRadius: 16,
                            offset: const Offset(0, 6),
                          ),
                        ],
                ),
                child: CustomPaint(
                  painter: _HatchPainter(radius: 6 * scale),
                  child: const SizedBox.expand(),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Inner gold frame with 45° hatching (card back pattern).
class _HatchPainter extends CustomPainter {
  const _HatchPainter({required this.radius});

  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    canvas
      ..save()
      ..clipRRect(rrect);
    final hatch = Paint()
      ..color = AppColors.gold.withValues(alpha: 0.06)
      ..strokeWidth = 4;
    for (var d = -size.height; d < size.width; d += 8) {
      canvas.drawLine(
        Offset(d, size.height),
        Offset(d + size.height, 0),
        hatch,
      );
    }
    canvas.restore();
    canvas.drawRRect(
      rrect,
      Paint()
        ..style = PaintingStyle.stroke
        ..color = AppColors.gold.withValues(alpha: 0.35),
    );
  }

  @override
  bool shouldRepaint(covariant _HatchPainter old) => old.radius != radius;
}
