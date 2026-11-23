import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Renders an `AppIcons` stroke path in [color].
class AppIcon extends StatelessWidget {
  const AppIcon(
    this.path, {
    super.key,
    this.size = 24,
    this.color,
    this.strokeWidth = 1.7,
    this.filled = false,
    this.semanticLabel,
  });

  final String path;
  final double size;
  final Color? color;
  final double strokeWidth;
  final bool filled;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final c = color ?? IconTheme.of(context).color ?? Colors.white;
    final hex =
        '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';
    final paint = filled
        ? 'fill="$hex" fill-opacity="${c.a}" stroke="none"'
        : 'fill="none" stroke="$hex" stroke-opacity="${c.a}" '
              'stroke-width="$strokeWidth" stroke-linecap="round" '
              'stroke-linejoin="round"';
    return SvgPicture.string(
      '<svg viewBox="0 0 24 24" xmlns="http://www.w3.org/2000/svg">'
      '<path d="$path" $paint/></svg>',
      width: size,
      height: size,
      semanticsLabel: semanticLabel,
      excludeFromSemantics: semanticLabel == null,
    );
  }
}
