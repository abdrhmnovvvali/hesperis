import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_decorations.dart';
import '../../../../core/constants/app_spacing.dart';
import 'ritual_palette.dart';

/// Tappable rounded card used across the Ritual screens.
class RitualCard extends StatelessWidget {
  const RitualCard({
    required this.child,
    super.key,
    this.onTap,
    this.hero = false,
    this.padding = const EdgeInsets.all(AppSpacing.md),
    this.radius = AppRadii.lg,
    this.semanticLabel,
  });

  final Widget child;
  final VoidCallback? onTap;

  /// Gradient hero background (moon card, day detail).
  final bool hero;
  final EdgeInsets padding;
  final double radius;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
      side: BorderSide(
        color: hero ? RitualPalette.heroBorder : AppColors.lineSubtle,
      ),
    );
    Widget content = Padding(padding: padding, child: child);
    if (onTap != null) content = InkWell(onTap: onTap, child: content);
    final card = Material(
      color: hero ? AppColors.transparent : RitualPalette.card,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: hero
          ? Ink(
              decoration: BoxDecoration(
                gradient: AppGradients.heroCard,
                borderRadius: BorderRadius.circular(radius),
              ),
              child: content,
            )
          : content,
    );
    if (semanticLabel == null) return card;
    return Semantics(
      button: onTap != null,
      label: semanticLabel,
      excludeSemantics: true,
      child: card,
    );
  }
}

/// Horizontally scrolling row of chips.
class RitualChipRow extends StatelessWidget {
  const RitualChipRow({required this.children, super.key, this.label});

  final List<Widget> children;
  final String? label;

  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    container: true,
    child: SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
      child: Row(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const SizedBox(width: 6),
            children[i],
          ],
        ],
      ),
    ),
  );
}
