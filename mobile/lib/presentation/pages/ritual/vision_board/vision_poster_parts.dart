import 'dart:io';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../data/models/local/ritual/vision_board_model.dart';
import '../../../widgets/background/star_background.dart';
import '../widgets/ritual_palette.dart';

/// What the exported image is for.
enum VisionPosterFormat {
  /// Lock screen: the top is left free for the clock, the bottom for the
  /// flashlight and camera buttons.
  wallpaper(top: 0.27, bottom: 0.11),

  /// Instagram / WhatsApp story, 9:16.
  story(top: 0.07, bottom: 0.06);

  const VisionPosterFormat({required this.top, required this.bottom});

  final double top;
  final double bottom;
}

/// The board's pieces as the templates use them.
extension VisionBoardPieces on VisionBoardModel {
  /// Photo and colour tiles, in board order.
  List<VisionItemModel> get pictures =>
      items.where((e) => e.type == VisionItemType.mood).toList();

  String? get firstQuote => items
      .where((e) => e.type == VisionItemType.quote && e.text.isNotEmpty)
      .map((e) => e.text)
      .firstOrNull;

  List<String> get openGoals => [
    for (final item in items.where((e) => e.type == VisionItemType.goals))
      ...item.goals.where((g) => !g.done).map((g) => g.text),
  ];

  /// Short lines for headlines: captions first, then open goals.
  List<String> get headlines => [
    ...pictures.map((e) => e.text).where((t) => t.isNotEmpty),
    ...openGoals,
  ];
}

String romanNumeral(int n) {
  if (n <= 0) return '0';
  const values = [10, 9, 5, 4, 1];
  const symbols = ['X', 'IX', 'V', 'IV', 'I'];
  final out = StringBuffer();
  var rest = n;
  for (var i = 0; i < values.length; i++) {
    while (rest >= values[i]) {
      out.write(symbols[i]);
      rest -= values[i];
    }
  }
  return out.toString();
}

/// Formats [date] in the app language, falling back to the default locale.
String posterDate(BuildContext context, DateTime date, String pattern) {
  final locale = Localizations.localeOf(context).languageCode;
  try {
    return DateFormat(pattern, locale).format(date);
  } catch (_) {
    return DateFormat(pattern).format(date);
  }
}

/// A user photo with a colour fallback when the file is gone.
class VisionPhoto extends StatelessWidget {
  const VisionPhoto({required this.file, super.key, this.cacheWidth});

  final File file;
  final int? cacheWidth;

  @override
  Widget build(BuildContext context) => Image.file(
    file,
    fit: BoxFit.cover,
    cacheWidth: cacheWidth,
    gaplessPlayback: true,
    errorBuilder: (_, _, _) =>
        const DecoratedBox(decoration: BoxDecoration(gradient: _fallback)),
  );

  static const _fallback = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [AppColors.violetDeep, AppColors.bgBase],
  );
}

/// A tile's picture: the photo, or its colour gradient.
class PosterPicture extends StatelessWidget {
  const PosterPicture({
    required this.item,
    required this.photoFile,
    super.key,
    this.radius = AppRadii.md,
    this.border,
    this.shape = BoxShape.rectangle,
    this.cacheWidth = 900,
  });

  final VisionItemModel item;
  final File Function(String name) photoFile;
  final double radius;
  final BoxBorder? border;
  final BoxShape shape;

  /// Decode width; smaller for the many tiles of a collage.
  final int cacheWidth;

  @override
  Widget build(BuildContext context) => Container(
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      gradient: RitualPalette.mood(item.palette),
      shape: shape,
      borderRadius: shape == BoxShape.circle
          ? null
          : BorderRadius.circular(radius),
      border: border,
    ),
    child: item.photo == null
        ? null
        : VisionPhoto(file: photoFile(item.photo!), cacheWidth: cacheWidth),
  );
}

/// Night sky behind the dark templates.
class PosterSky extends StatelessWidget {
  const PosterSky({super.key});

  static const top = Color(0xFF221A48);

  @override
  Widget build(BuildContext context) => const Stack(
    fit: StackFit.expand,
    children: [
      DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [top, AppColors.bgDeep],
          ),
        ),
      ),
      StarBackground(density: 70, color: AppColors.transparent),
    ],
  );
}

class PosterFooter extends StatelessWidget {
  const PosterFooter({super.key, this.color});

  final Color? color;

  @override
  Widget build(BuildContext context) => Text(
    'H E S P E R I S',
    textAlign: TextAlign.center,
    style: AppTextStyles.overline.copyWith(
      color: color ?? AppColors.gold.withValues(alpha: 0.7),
      letterSpacing: 2,
    ),
  );
}

/// Pads the content to the format's safe area and adds the footer.
class PosterFrame extends StatelessWidget {
  const PosterFrame({
    required this.format,
    required this.child,
    super.key,
    this.background = const PosterSky(),
    this.footerColor,
    this.side = 0.07,
    this.minHeight = 0,
  });

  final VisionPosterFormat format;
  final Widget child;
  final Widget background;
  final Color? footerColor;

  /// Horizontal padding as a share of the width.
  final double side;

  /// The content is laid out at least this tall and scaled down to fit,
  /// so a short wallpaper area shrinks the design instead of clipping it.
  final double minHeight;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) => ClipRect(
      child: Stack(
        fit: StackFit.expand,
        children: [
          background,
          Padding(
            padding: EdgeInsets.fromLTRB(
              c.maxWidth * side,
              c.maxHeight * format.top,
              c.maxWidth * side,
              c.maxHeight * format.bottom,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: minHeight <= 0
                      ? child
                      : LayoutBuilder(
                          builder: (context, inner) =>
                              inner.maxHeight >= minHeight
                              ? child
                              : FittedBox(
                                  child: SizedBox(
                                    width: inner.maxWidth,
                                    height: minHeight,
                                    child: child,
                                  ),
                                ),
                        ),
                ),
                const SizedBox(height: AppSpacing.sm),
                PosterFooter(color: footerColor),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

/// A small caption chip over a picture.
class PosterCaption extends StatelessWidget {
  const PosterCaption({required this.text, super.key, this.size = 10});

  final String text;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
    decoration: BoxDecoration(
      color: RitualPalette.captionChip,
      borderRadius: BorderRadius.circular(AppRadii.xs),
    ),
    child: Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: size,
        fontWeight: FontWeight.w600,
        color: AppColors.textPrimary,
      ),
    ),
  );
}
