import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../data/models/local/ritual/vision_board_model.dart';
import 'vision_add_sheet.dart';
import 'vision_poster.dart';
import 'vision_poster_parts.dart';

/// Colours of one collage look.
class CollageStyle {
  const CollageStyle({
    required this.gutter,
    required this.paper,
    required this.ink,
    required this.label,
    required this.labelInk,
    this.accent,
  });

  /// The lines between photos.
  final Color gutter;

  /// Title card and notes.
  final Color paper;
  final Color ink;

  /// Category tags.
  final Color label;
  final Color labelInk;

  /// Border of the title card, if any.
  final Color? accent;

  static const cream = CollageStyle(
    gutter: Color(0xFFEFE7D6),
    paper: Color(0xFFFBF7EE),
    ink: Color(0xFF2B2620),
    label: Color(0xFF1C1915),
    labelInk: Color(0xFFFBF7EE),
  );

  static const white = CollageStyle(
    gutter: Color(0xFFFFFFFF),
    paper: Color(0xFFFFFFFF),
    ink: Color(0xFF14102B),
    label: Color(0xFFFFFFFF),
    labelInk: Color(0xFF14102B),
  );

  static const night = CollageStyle(
    gutter: AppColors.bgDeep,
    paper: Color(0xFF14102B),
    ink: AppColors.gold,
    label: Color(0xFF14102B),
    labelInk: AppColors.gold,
    accent: AppColors.gold,
  );
}

/// Splits [r] into [n] rectangles with no gaps: each step cuts the longer
/// side, giving one part about half (or, every other level, a third) of
/// the tiles, so the sizes vary but no tile gets too thin.
List<Rect> collageRects(Rect r, int n, [int depth = 0]) {
  if (n <= 1) return [r];
  final k = n >= 5 && depth.isOdd ? n ~/ 3 : n ~/ 2;
  final t = k / n;
  if (r.width > r.height * 0.9) {
    final x = r.left + r.width * t;
    return [
      ...collageRects(Rect.fromLTRB(r.left, r.top, x, r.bottom), k, depth + 1),
      ...collageRects(
        Rect.fromLTRB(x, r.top, r.right, r.bottom),
        n - k,
        depth + 1,
      ),
    ];
  }
  final y = r.top + r.height * t;
  return [
    ...collageRects(Rect.fromLTRB(r.left, r.top, r.right, y), k, depth + 1),
    ...collageRects(
      Rect.fromLTRB(r.left, y, r.right, r.bottom),
      n - k,
      depth + 1,
    ),
  ];
}

/// Every picture on the board, edge to edge, with a torn-paper title in
/// the middle and a tag on the first picture of each category.
class CollagePoster extends StatelessWidget {
  const CollagePoster({
    required this.data,
    required this.format,
    required this.style,
    super.key,
  });

  final VisionPosterData data;
  final VisionPosterFormat format;
  final CollageStyle style;

  static const maxPictures = 30;

  /// Colour tiles so an empty board still makes a picture.
  static final _placeholders = [
    for (var i = 0; i < 6; i++)
      VisionItemModel(
        id: 'p$i',
        type: VisionItemType.mood,
        category: VisionCategory.values[i % 4],
        createdAt: DateTime(2000),
        palette: i,
      ),
  ];

  @override
  Widget build(BuildContext context) {
    final pictures = data.board.pictures.take(maxPictures).toList();
    final real = pictures.isNotEmpty;
    final tiles = real ? pictures : _placeholders;
    final quote = data.board.firstQuote;
    return LayoutBuilder(
      builder: (context, box) {
        final size = box.biggest;
        final w = size.width;
        final gap = w * 0.009;
        final rects = collageRects(Offset.zero & size, tiles.length);
        final cache = tiles.length > 12 ? 400 : 700;
        final tagged = <VisionCategory>{};
        return ColoredBox(
          color: style.gutter,
          child: Stack(
            children: [
              for (var i = 0; i < tiles.length; i++)
                Positioned.fromRect(
                  rect: rects[i].deflate(gap / 2),
                  child: PosterPicture(
                    item: tiles[i],
                    photoFile: data.photoFile,
                    radius: 0,
                    cacheWidth: cache,
                  ),
                ),
              if (real)
                for (var i = 0; i < tiles.length; i++)
                  if (tagged.add(tiles[i].category))
                    Positioned(
                      left: rects[i].left + gap + w * 0.02,
                      bottom: size.height - rects[i].bottom + gap + w * 0.02,
                      child: _Tag(
                        text: tiles[i].text.isNotEmpty
                            ? tiles[i].text
                            : tiles[i].category.label(context),
                        style: style,
                        scale: w / 360,
                        maxWidth: rects[i].width - gap - w * 0.04,
                      ),
                    ),
              Align(
                alignment: Alignment(
                  0,
                  format == VisionPosterFormat.wallpaper ? 0.12 : -0.05,
                ),
                child: _TitleCard(
                  title: data.title,
                  style: style,
                  width: w * 0.66,
                  scale: w / 360,
                ),
              ),
              if (quote != null)
                Align(
                  alignment: Alignment(
                    0,
                    format == VisionPosterFormat.wallpaper ? 0.5 : 0.45,
                  ),
                  child: _Note(
                    text: quote,
                    style: style,
                    width: w * 0.58,
                    scale: w / 360,
                  ),
                ),
              Positioned(
                left: 0,
                right: 0,
                bottom: size.height * format.bottom * 0.55,
                child: Center(
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: w * 0.03,
                      vertical: w * 0.008,
                    ),
                    color: style.paper,
                    child: PosterFooter(
                      color: style.ink.withValues(alpha: 0.8),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _TitleCard extends StatelessWidget {
  const _TitleCard({
    required this.title,
    required this.style,
    required this.width,
    required this.scale,
  });

  final String title;
  final CollageStyle style;
  final double width;
  final double scale;

  @override
  Widget build(BuildContext context) => Transform.rotate(
    angle: -0.045,
    child: ClipPath(
      clipper: const _TornEdges(),
      child: Container(
        width: width,
        padding: EdgeInsets.fromLTRB(
          14 * scale,
          18 * scale,
          14 * scale,
          18 * scale,
        ),
        decoration: BoxDecoration(
          color: style.paper,
          border: style.accent == null
              ? null
              : Border.symmetric(
                  horizontal: BorderSide(color: style.accent!, width: 1.2),
                ),
        ),
        child: Text(
          title,
          textAlign: TextAlign.center,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.h2.copyWith(
            color: style.ink,
            fontSize: 30 * scale,
            height: 1.05,
            fontStyle: FontStyle.italic,
          ),
        ),
      ),
    ),
  );
}

/// Zigzag top and bottom edges, like paper torn from a notebook.
class _TornEdges extends CustomClipper<Path> {
  const _TornEdges();

  @override
  Path getClip(Size size) {
    const teeth = 22;
    final step = size.width / teeth;
    final d = size.height * 0.04;
    final path = Path()..moveTo(0, d);
    for (var i = 0; i < teeth; i++) {
      path.lineTo(step * (i + 0.5), i.isEven ? 0 : d * 1.6);
      path.lineTo(step * (i + 1), d);
    }
    path.lineTo(size.width, size.height - d);
    for (var i = teeth - 1; i >= 0; i--) {
      path.lineTo(
        step * (i + 0.5),
        i.isEven ? size.height : size.height - d * 1.6,
      );
      path.lineTo(step * i, size.height - d);
    }
    return path..close();
  }

  @override
  bool shouldReclip(_TornEdges old) => false;
}

class _Tag extends StatelessWidget {
  const _Tag({
    required this.text,
    required this.style,
    required this.scale,
    required this.maxWidth,
  });

  final String text;
  final CollageStyle style;
  final double scale;
  final double maxWidth;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(maxWidth: maxWidth.clamp(0, double.infinity)),
    child: Container(
      padding: EdgeInsets.symmetric(horizontal: 5 * scale, vertical: 2 * scale),
      color: style.label,
      child: Text(
        text.toUpperCase(),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 8.5 * scale,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.2,
          color: style.labelInk,
        ),
      ),
    ),
  );
}

class _Note extends StatelessWidget {
  const _Note({
    required this.text,
    required this.style,
    required this.width,
    required this.scale,
  });

  final String text;
  final CollageStyle style;
  final double width;
  final double scale;

  @override
  Widget build(BuildContext context) => Transform.rotate(
    angle: 0.035,
    child: Container(
      width: width,
      padding: EdgeInsets.all(9 * scale),
      color: style.paper,
      child: Text(
        '“$text”',
        textAlign: TextAlign.center,
        maxLines: 3,
        overflow: TextOverflow.ellipsis,
        style: AppTextStyles.quote.copyWith(
          color: style.ink,
          fontSize: 14 * scale,
          height: 1.2,
        ),
      ),
    ),
  );
}
