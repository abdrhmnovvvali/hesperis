import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_decorations.dart';
import '../../../../data/models/content/tarot_card_model.dart';
import 'tarot_card_art.dart';

/// Serif label used on card faces (numeral and name).
TextStyle _cardSerif(double size, {Color color = AppColors.textPrimary}) =>
    GoogleFonts.cormorantGaramond(
      fontSize: size,
      height: 1.1,
      fontWeight: FontWeight.w500,
      color: color,
    );

/// Face of a tarot card: numeral on top, line-art motif, name at the bottom.
/// Sizes scale with [width]; the card keeps a 0.61 aspect unless [height]
/// is given.
class TarotCardFace extends StatelessWidget {
  const TarotCardFace({
    required this.card,
    required this.width,
    super.key,
    this.height,
    this.reversed = false,
    this.highlighted = true,
    this.glow = false,
    this.muted = false,
    this.uppercaseName = true,
  });

  final TarotCardModel card;
  final double width;
  final double? height;

  /// Reversed cards are drawn upside down.
  final bool reversed;

  /// Gold border (otherwise the subtle card border).
  final bool highlighted;
  final bool glow;

  /// Greyed motif (locked library cards).
  final bool muted;
  final bool uppercaseName;

  @override
  Widget build(BuildContext context) {
    final h = height ?? width / 0.615;
    final numeralSize = (width * 0.1).clamp(11.0, 20.0);
    final nameSize = (width * 0.115).clamp(12.0, 24.0);
    final pad = width * 0.07;

    final face = Container(
      width: width,
      height: h,
      padding: EdgeInsets.symmetric(horizontal: pad * 0.8, vertical: pad),
      decoration: BoxDecoration(
        gradient: AppGradients.tarotCard,
        borderRadius: BorderRadius.circular(width * 0.11),
        border: Border.all(
          color: highlighted ? AppColors.gold : AppColors.line,
          width: highlighted && width > 150 ? 1.2 : 1,
        ),
        boxShadow: glow
            ? [
                BoxShadow(
                  color: AppColors.gold.withValues(alpha: 0.28),
                  blurRadius: width * 0.3,
                ),
              ]
            : null,
      ),
      child: Column(
        children: [
          Text(
            card.numeral,
            style: _cardSerif(numeralSize, color: AppColors.gold),
          ),
          Expanded(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: pad * 0.5),
              child: SvgPicture.string(
                TarotCardArt.svg(card, muted: muted),
                excludeFromSemantics: true,
              ),
            ),
          ),
          // Break only between words (max 2 lines) and shrink to fit, so
          // long names never split mid-word on small cards.
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              _twoLines(uppercaseName ? card.name.toUpperCase() : card.name),
              style: _cardSerif(nameSize)
                  .copyWith(letterSpacing: uppercaseName ? nameSize * 0.1 : 0),
              textAlign: TextAlign.center,
              maxLines: 2,
            ),
          ),
        ],
      ),
    );

    return reversed ? RotatedBox(quarterTurns: 2, child: face) : face;
  }
}

/// Face-down card with the moon emblem.
class TarotCardBack extends StatelessWidget {
  const TarotCardBack({
    required this.width,
    super.key,
    this.height,
    this.highlighted = true,
    this.glow = false,
  });

  final double width;
  final double? height;
  final bool highlighted;
  final bool glow;

  @override
  Widget build(BuildContext context) {
    final h = height ?? width / 0.615;
    final radius = width * 0.09;
    return Container(
      width: width,
      height: h,
      padding: EdgeInsets.all(width * 0.05),
      decoration: BoxDecoration(
        gradient: AppGradients.tarotCard,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: highlighted ? AppColors.gold : AppColors.lineStrong,
        ),
        boxShadow: glow
            ? [
                BoxShadow(
                  color: AppColors.gold.withValues(alpha: 0.28),
                  blurRadius: width * 0.3,
                ),
              ]
            : null,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius * 0.7),
          border: Border.all(color: AppColors.gold.withValues(alpha: 0.4)),
        ),
        child: Center(
          child: SvgPicture.string(
            TarotCardArt.moonEmblem(),
            width: width * 0.5,
            height: width * 0.5,
            excludeFromSemantics: true,
          ),
        ),
      ),
    );
  }
}

/// Small pill (orientation badge, keyword).
class TarotPill extends StatelessWidget {
  const TarotPill({
    required this.label,
    super.key,
    this.color = AppColors.lavender,
    this.background = AppColors.surface3,
    this.bold = false,
  });

  /// Düz / Tərs badge.
  factory TarotPill.orientation({
    required String label,
    required bool reversed,
    Key? key,
  }) {
    final color = reversed ? AppColors.error : AppColors.success;
    return TarotPill(
      key: key,
      label: label,
      color: color,
      background: color.withValues(alpha: 0.12),
      bold: true,
    );
  }

  final String label;
  final Color color;
  final Color background;
  final bool bold;

  @override
  Widget build(BuildContext context) => Container(
    height: 26,
    padding: const EdgeInsets.symmetric(horizontal: 10),
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(13),
    ),
    // Row(min) keeps the pill hugging its label inside a Wrap.
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
            color: color,
          ),
        ),
      ],
    ),
  );
}

/// Splits [name] into at most two lines at the word boundary closest to the
/// middle ("KUBOKLARIN DÖRDLÜYÜ" → "KUBOKLARIN\nDÖRDLÜYÜ").
String _twoLines(String name) {
  final words = name.split(' ');
  if (words.length < 2) return name;
  var best = 1;
  var bestDiff = 1 << 30;
  for (var i = 1; i < words.length; i++) {
    final left = words.take(i).join(' ').length;
    final right = words.skip(i).join(' ').length;
    final diff = (left - right).abs();
    if (diff < bestDiff) {
      bestDiff = diff;
      best = i;
    }
  }
  return '${words.take(best).join(' ')}\n${words.skip(best).join(' ')}';
}
