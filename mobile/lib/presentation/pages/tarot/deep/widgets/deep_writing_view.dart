import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../../core/constants/app_colors.dart';
import '../../../../../core/constants/app_decorations.dart';
import '../../../../../core/constants/app_icons.dart';
import '../../../../../core/constants/app_spacing.dart';
import '../../../../../core/constants/app_text_styles.dart';
import '../../../../../core/constants/locale_keys.dart';
import '../../../../../core/extensions/context_extensions.dart';
import '../../../../widgets/app_icon.dart';

/// Loading state of the deep reading: reads like the text is being written
/// (rotating status lines and lines of "ink" filling in), not a spinner.
class DeepWritingView extends StatefulWidget {
  const DeepWritingView({super.key});

  @override
  State<DeepWritingView> createState() => _DeepWritingViewState();
}

class _DeepWritingViewState extends State<DeepWritingView>
    with SingleTickerProviderStateMixin {
  static const _steps = [
    LocaleKeys.tarotDeepWriting1,
    LocaleKeys.tarotDeepWriting2,
    LocaleKeys.tarotDeepWriting3,
  ];

  late final AnimationController _ink = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  );
  Timer? _timer;
  int _step = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = MediaQuery.disableAnimationsOf(context);
    if (still) {
      _ink
        ..stop()
        ..value = 1;
    } else if (!_ink.isAnimating) {
      _ink.repeat();
    }
    _timer ??= Timer.periodic(const Duration(milliseconds: 2600), (_) {
      // Stays on the last line ("writing it for you") once reached.
      if (mounted && _step < _steps.length - 1) setState(() => _step++);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _ink.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.xxl,
        AppSpacing.page,
        AppSpacing.xl,
      ),
      child: Column(
        children: [
          AnimatedBuilder(
            animation: _ink,
            builder: (_, child) {
              final glow = 0.5 + 0.5 * math.sin(_ink.value * 2 * math.pi);
              return Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: AppGradients.heroCard,
                  border: Border.all(color: AppColors.line),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.gold.withValues(
                        alpha: 0.10 + 0.18 * glow,
                      ),
                      blurRadius: 24 + 16 * glow,
                    ),
                  ],
                ),
                child: child,
              );
            },
            child: const Center(
              child: AppIcon(
                AppIcons.sparkle,
                size: 30,
                color: AppColors.gold,
                filled: true,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Semantics(
            liveRegion: true,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 500),
              child: Text(
                context.tr(_steps[_step]),
                key: ValueKey(_step),
                textAlign: TextAlign.center,
                style: AppTextStyles.quote.copyWith(
                  fontSize: 19,
                  color: AppColors.lavender,
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          ExcludeSemantics(
            child: Container(
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                color: AppColors.surface1.withValues(alpha: 0.92),
                borderRadius: BorderRadius.circular(AppRadii.lg),
                border: Border.all(color: AppColors.lineSubtle),
              ),
              child: AnimatedBuilder(
                animation: _ink,
                builder: (_, _) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 12,
                  children: [
                    for (final (i, width) in const [
                      0.94,
                      0.86,
                      0.9,
                      0.62,
                    ].indexed)
                      _InkLine(
                        // Lines fill one after another, like handwriting.
                        progress: ((_ink.value * 4) - i).clamp(0.0, 1.0),
                        widthFactor: width,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InkLine extends StatelessWidget {
  const _InkLine({required this.progress, required this.widthFactor});

  final double progress;
  final double widthFactor;

  @override
  Widget build(BuildContext context) {
    return FractionallySizedBox(
      widthFactor: widthFactor,
      alignment: Alignment.centerLeft,
      child: Container(
        height: 10,
        decoration: BoxDecoration(
          color: AppColors.surface3,
          borderRadius: BorderRadius.circular(5),
        ),
        alignment: Alignment.centerLeft,
        child: FractionallySizedBox(
          widthFactor: Curves.easeOutCubic.transform(progress),
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppColors.gold.withValues(alpha: 0.55),
                  AppColors.gold.withValues(alpha: 0.2),
                ],
              ),
              borderRadius: BorderRadius.circular(5),
            ),
          ),
        ),
      ),
    );
  }
}
