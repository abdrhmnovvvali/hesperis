import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';

/// Breath phase at [seconds] into a 4-4-6 cycle: (phase index, 0…1 scale).
/// Phase 0 = in, 1 = hold, 2 = out. Scale goes 0 → 1 → 1 → 0.
(int, double) breathAt(double seconds) {
  final t = seconds % BreathingMoon.cycleSeconds;
  if (t < 4) return (0, Curves.easeInOut.transform(t / 4));
  if (t < 8) return (1, 1);
  return (2, 1 - Curves.easeInOut.transform((t - 8) / 6));
}

/// Moon with a halo that brightens per step; on the breath step a ring
/// expands for 4 s, holds 4 s and contracts for 6 s.
class BreathingMoon extends StatefulWidget {
  const BreathingMoon({
    required this.moon,
    required this.intensity,
    required this.breathing,
    required this.inLabel,
    required this.holdLabel,
    required this.outLabel,
    required this.semanticLabel,
    super.key,
  });

  static const cycleSeconds = 14;

  final Widget moon;

  /// 0…1 — halo strength.
  final double intensity;
  final bool breathing;
  final String inLabel;
  final String holdLabel;
  final String outLabel;
  final String semanticLabel;

  @override
  State<BreathingMoon> createState() => _BreathingMoonState();
}

class _BreathingMoonState extends State<BreathingMoon>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: BreathingMoon.cycleSeconds),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(BreathingMoon old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    final animate =
        widget.breathing && !MediaQuery.disableAnimationsOf(context);
    if (animate && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!animate && _controller.isAnimating) {
      _controller
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final alpha = 0.18 + widget.intensity * 0.18;
    return Semantics(
      image: true,
      label: widget.semanticLabel,
      child: SizedBox(
        width: 200,
        height: widget.breathing ? 228 : 200,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final (phase, s) = widget.breathing
                ? breathAt(_controller.value * BreathingMoon.cycleSeconds)
                : (0, 0.0);
            return Column(
              children: [
                SizedBox.square(
                  dimension: 200,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 600),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              AppColors.gold.withValues(alpha: alpha),
                              AppColors.gold.withValues(alpha: alpha),
                              AppColors.bgBase.withValues(alpha: 0),
                            ],
                            stops: const [0, 0.3, 0.7],
                          ),
                        ),
                      ),
                      if (widget.breathing)
                        Container(
                          width: 150 + 46 * s,
                          height: 150 + 46 * s,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppColors.gold.withValues(
                                alpha: 0.25 + 0.35 * s,
                              ),
                            ),
                          ),
                        ),
                      ExcludeSemantics(child: widget.moon),
                    ],
                  ),
                ),
                if (widget.breathing)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      [
                        widget.inLabel,
                        widget.holdLabel,
                        widget.outLabel,
                      ][phase],
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.lavender,
                        letterSpacing: 1,
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
