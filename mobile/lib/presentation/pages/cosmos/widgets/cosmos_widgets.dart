import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_icons.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/constants/locale_keys.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../widgets/app_icon.dart';
import '../../../widgets/feedback/state_views.dart';

/// Round zodiac badge with a soft radial fill (sign header, compatibility).
class GlyphBadge extends StatelessWidget {
  const GlyphBadge({
    required this.glyph,
    super.key,
    this.size = 60,
    this.glyphSize = 30,
    this.color = AppColors.gold,
    this.borderColor,
    this.glow = false,
    this.semanticLabel,
  });

  final String glyph;
  final double size;
  final double glyphSize;
  final Color color;
  final Color? borderColor;
  final bool glow;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) => Semantics(
    label: semanticLabel,
    excludeSemantics: semanticLabel != null,
    child: Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const RadialGradient(
          colors: [Color(0xFF2A2150), AppColors.surface2],
          stops: [0, 0.7],
        ),
        border: Border.all(color: borderColor ?? color.withValues(alpha: 0.6)),
        boxShadow: glow
            ? [
                BoxShadow(
                  color: AppColors.gold.withValues(alpha: 0.18),
                  blurRadius: 24,
                ),
              ]
            : null,
      ),
      child: Text(glyph, style: AppTextStyles.glyph(glyphSize, color: color)),
    ),
  );
}

/// Small rounded square holding a glyph or number (list rows).
class GlyphBox extends StatelessWidget {
  const GlyphBox({
    required this.glyph,
    super.key,
    this.size = 32,
    this.radius,
    this.glyphSize = 16,
    this.color = AppColors.gold,
    this.serif = false,
  });

  final String glyph;
  final double size;
  final double? radius;
  final double glyphSize;
  final Color color;

  /// Use the serif face (numbers) instead of the symbol font.
  final bool serif;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: AppColors.surface3,
      borderRadius: BorderRadius.circular(radius ?? size / 2),
    ),
    child: Text(
      glyph,
      style: serif
          ? AppTextStyles.h3.copyWith(
              fontSize: glyphSize,
              color: color,
              height: 1,
            )
          : AppTextStyles.glyph(glyphSize, color: color),
      maxLines: 1,
    ),
  );
}

/// Shown when the user has no birth data yet.
class CosmosNoProfile extends StatelessWidget {
  const CosmosNoProfile({super.key});

  @override
  Widget build(BuildContext context) => Center(
    child: EmptyState(
      title: context.tr(LocaleKeys.cosmosNoProfileTitle),
      message: context.tr(LocaleKeys.cosmosNoProfileMessage),
    ),
  );
}

/// Gold-tinted premium teaser row (→ paywall).
class PremiumTeaserCard extends StatelessWidget {
  const PremiumTeaserCard({
    required this.title,
    required this.subtitle,
    required this.onTap,
    super.key,
  });

  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: Material(
      color: AppColors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AppColors.gold.withValues(alpha: 0.16),
                AppColors.violet.withValues(alpha: 0.18),
              ],
            ),
            border: Border.all(color: AppColors.gold.withValues(alpha: 0.45)),
          ),
          child: Row(
            spacing: AppSpacing.sm,
            children: [
              const AppIcon(
                AppIcons.sparkle,
                size: 22,
                color: AppColors.gold,
                filled: true,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Text(
                      title,
                      style: AppTextStyles.titleSmall.copyWith(fontSize: 14),
                    ),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const AppIcon(AppIcons.chevron, size: 18, color: AppColors.gold),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Translucent bordered card used across the Cosmos screens.
class CosmosPanel extends StatelessWidget {
  const CosmosPanel({
    required this.child,
    super.key,
    this.padding = const EdgeInsets.all(14),
    this.radius = 18,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;

  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: const Color(0xEB120F24),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: AppColors.lineSubtle),
    ),
    child: child,
  );
}

/// Paints a dashed rounded-rectangle border (invite card).
class DashedBorderPainter extends CustomPainter {
  const DashedBorderPainter({
    required this.color,
    this.radius = 18,
    this.dash = 5,
    this.gap = 4,
  });

  final Color color;
  final double radius;
  final double dash;
  final double gap;

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(
      (Offset.zero & size).deflate(0.5),
      Radius.circular(radius),
    );
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (final metric in (Path()..addRRect(rrect)).computeMetrics()) {
      var d = 0.0;
      while (d < metric.length) {
        canvas.drawPath(metric.extractPath(d, d + dash), paint);
        d += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(DashedBorderPainter old) => old.color != color;
}
