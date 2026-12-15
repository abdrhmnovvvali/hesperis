import 'dart:math';

import 'package:flutter/material.dart';

import '../../../../core/astro/zodiac.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/constants/locale_keys.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/extensions/zodiac_l10n.dart';
import '../../../../data/models/local/ritual/vision_board_model.dart';
import 'vision_add_sheet.dart';
import 'vision_poster.dart';
import 'vision_poster_parts.dart';

// ── Ticket ──────────────────────────────────────────────────────────────

/// A boarding pass from this year to the board's year: the Sun sign is
/// the gate, the Moon sign the seat, the next New Moon the departure.
class TicketPoster extends StatelessWidget {
  const TicketPoster({required this.data, required this.format, super.key});

  final VisionPosterData data;
  final VisionPosterFormat format;

  static const _paper = Color(0xFFF4F0FF);
  static const _ink = Color(0xFF26215C);
  static const _muted = Color(0xFF7A7396);
  static const _accent = Color(0xFF854F0B);

  @override
  Widget build(BuildContext context) {
    final info = data.info;
    final pictures = data.board.pictures
        .take(VisionTemplate.ticket.maxPictures)
        .toList();
    final quote = data.board.firstQuote;
    String sign(ZodiacSign? s) => s == null ? '—' : s.label(context);

    Widget field(String label, String value, {ZodiacSign? glyph}) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.tr(label).toUpperCase(),
          style: const TextStyle(
            fontSize: 9,
            letterSpacing: 1.2,
            color: _muted,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 2),
        Row(
          spacing: 4,
          children: [
            if (glyph != null)
              Text(glyph.glyph, style: AppTextStyles.glyph(13, color: _ink)),
            Flexible(
              child: Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: _ink,
                ),
              ),
            ),
          ],
        ),
      ],
    );

    final year = TextStyle(
      fontFamily: AppTextStyles.h1.fontFamily,
      fontSize: 34,
      height: 1,
      color: _ink,
    );

    return PosterFrame(
      format: format,
      minHeight: 520,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            decoration: BoxDecoration(
              color: _paper,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        context.tr(LocaleKeys.ritualVbTicketTitle),
                        style: const TextStyle(
                          fontSize: 10,
                          letterSpacing: 1.6,
                          fontWeight: FontWeight.w700,
                          color: _accent,
                        ),
                      ),
                    ),
                    Text(
                      'HSP ${data.year}',
                      style: const TextStyle(fontSize: 10, color: _muted),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Flexible(
                      child: FittedBox(
                        child: Text('${data.year - 1}', style: year),
                      ),
                    ),
                    const Expanded(
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: 8),
                        child: Row(
                          children: [
                            Expanded(child: Divider(color: _muted)),
                            Padding(
                              padding: EdgeInsets.symmetric(horizontal: 4),
                              child: Icon(
                                Icons.flight_takeoff,
                                size: 20,
                                color: _ink,
                              ),
                            ),
                            Expanded(child: Divider(color: _muted)),
                          ],
                        ),
                      ),
                    ),
                    Flexible(
                      child: FittedBox(
                        child: Text('${data.year}', style: year),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  data.title,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11, color: _muted),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: field(
                        LocaleKeys.ritualVbTicketPassenger,
                        info.name ?? '—',
                      ),
                    ),
                    Expanded(
                      child: field(
                        LocaleKeys.ritualVbTicketDeparture,
                        posterDate(context, info.nextNewMoon, 'd MMM'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: field(
                        LocaleKeys.ritualVbTicketGate,
                        sign(info.sun),
                        glyph: info.sun,
                      ),
                    ),
                    Expanded(
                      child: field(
                        LocaleKeys.ritualVbTicketSeat,
                        sign(info.moon),
                        glyph: info.moon,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const _Perforation(),
                const SizedBox(height: 12),
                for (var row = 0; row < pictures.length; row += 3)
                  Padding(
                    padding: EdgeInsets.only(top: row == 0 ? 0 : 6),
                    child: Row(
                      spacing: 6,
                      children: [
                        for (var i = row; i < row + 3; i++)
                          Expanded(
                            child: AspectRatio(
                              aspectRatio: pictures.length > 3 ? 1.4 : 1,
                              child: i < pictures.length
                                  ? PosterPicture(
                                      item: pictures[i],
                                      photoFile: data.photoFile,
                                      radius: 6,
                                    )
                                  : const SizedBox(),
                            ),
                          ),
                      ],
                    ),
                  ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 30,
                  child: CustomPaint(
                    painter: _BarcodePainter(seed: data.title.hashCode),
                  ),
                ),
              ],
            ),
          ),
          if (quote != null) ...[
            const SizedBox(height: AppSpacing.md),
            Text(
              '“$quote”',
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.quote.copyWith(
                color: AppColors.gold,
                fontSize: 17,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Perforation extends StatelessWidget {
  const _Perforation();

  @override
  Widget build(BuildContext context) =>
      SizedBox(height: 2, child: CustomPaint(painter: _DashPainter()));
}

class _DashPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = TicketPoster._muted.withValues(alpha: 0.6)
      ..strokeWidth = 1.2;
    for (var x = 0.0; x < size.width; x += 8) {
      canvas.drawLine(Offset(x, 1), Offset(min(x + 4, size.width), 1), p);
    }
  }

  @override
  bool shouldRepaint(_DashPainter old) => false;
}

class _BarcodePainter extends CustomPainter {
  const _BarcodePainter({required this.seed});

  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    final rnd = Random(seed);
    final p = Paint()..color = TicketPoster._ink;
    var x = 0.0;
    while (x < size.width) {
      final w = (rnd.nextInt(3) + 1).toDouble();
      canvas.drawRect(Rect.fromLTWH(x, 0, w, size.height), p);
      x += w + rnd.nextInt(3) + 1;
    }
  }

  @override
  bool shouldRepaint(_BarcodePainter old) => old.seed != seed;
}

// ── Tarot ───────────────────────────────────────────────────────────────

/// Three tiles as the user's own tarot cards, named after Major Arcana
/// that fit their category.
class TarotPoster extends StatelessWidget {
  const TarotPoster({required this.data, required this.format, super.key});

  final VisionPosterData data;
  final VisionPosterFormat format;

  static const _cards = {
    VisionCategory.love: [
      (6, LocaleKeys.ritualVbTarotLovers),
      (3, LocaleKeys.ritualVbTarotEmpress),
    ],
    VisionCategory.career: [
      (7, LocaleKeys.ritualVbTarotChariot),
      (1, LocaleKeys.ritualVbTarotMagician),
    ],
    VisionCategory.money: [
      (10, LocaleKeys.ritualVbTarotWheel),
      (19, LocaleKeys.ritualVbTarotSun),
    ],
    VisionCategory.travel: [
      (21, LocaleKeys.ritualVbTarotWorld),
      (0, LocaleKeys.ritualVbTarotFool),
    ],
  };
  static const _star = (17, LocaleKeys.ritualVbTarotStar);

  @override
  Widget build(BuildContext context) {
    final pictures = data.board.pictures
        .take(VisionTemplate.tarot.maxPictures)
        .toList();
    final used = <String>{};
    final cards = <(int, String, VisionItemModel?)>[];
    for (final p in pictures) {
      final options = _cards[p.category]!;
      final pick = options.firstWhere(
        (c) => !used.contains(c.$2),
        orElse: () => options.first,
      );
      used.add(pick.$2);
      cards.add((pick.$1, pick.$2, p));
    }
    while (cards.length < 3) {
      cards.add((_star.$1, _star.$2, null));
    }
    // The strongest card in the middle, raised.
    final order = [cards[1], cards[0], cards[2]];
    final goals = data.board.openGoals.take(3).toList();
    final quote = data.board.firstQuote;

    return PosterFrame(
      format: format,
      side: 0.06,
      minHeight: 500,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            data.title,
            textAlign: TextAlign.center,
            maxLines: 2,
            style: AppTextStyles.h2.copyWith(color: AppColors.gold),
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            spacing: 8,
            children: [
              for (var i = 0; i < 3; i++)
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(bottom: i == 1 ? 18 : 0),
                    child: _TarotCard(
                      numeral: order[i].$1,
                      name: context.tr(order[i].$2),
                      item: order[i].$3,
                      data: data,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            quote == null
                ? context.tr(LocaleKeys.ritualVbTarotMessage)
                : '“$quote”',
            textAlign: TextAlign.center,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.quote.copyWith(
              color: AppColors.textPrimary,
              fontSize: 18,
            ),
          ),
          if (goals.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            for (final g in goals) GoalLine(text: g),
          ],
        ],
      ),
    );
  }
}

class _TarotCard extends StatelessWidget {
  const _TarotCard({
    required this.numeral,
    required this.name,
    required this.item,
    required this.data,
  });

  final int numeral;
  final String name;
  final VisionItemModel? item;
  final VisionPosterData data;

  @override
  Widget build(BuildContext context) => AspectRatio(
    aspectRatio: 0.56,
    child: Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: const Color(0xFF120F24),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.gold, width: 1.2),
      ),
      child: Column(
        children: [
          Text(
            romanNumeral(numeral),
            style: AppTextStyles.quote.copyWith(
              fontSize: 12,
              fontStyle: FontStyle.normal,
              color: AppColors.gold,
            ),
          ),
          const SizedBox(height: 3),
          Expanded(
            child: item == null
                ? Container(
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: AppColors.gold.withValues(alpha: 0.3),
                      ),
                    ),
                    child: const Icon(
                      Icons.auto_awesome,
                      color: AppColors.gold,
                      size: 26,
                    ),
                  )
                : PosterPicture(
                    item: item!,
                    photoFile: data.photoFile,
                    radius: 6,
                  ),
          ),
          const SizedBox(height: 4),
          Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.quote.copyWith(
              fontSize: 12,
              fontStyle: FontStyle.normal,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    ),
  );
}

// ── Newspaper ───────────────────────────────────────────────────────────

/// The front page of 31 December of the board's year, reporting the
/// user's goals as done.
class NewspaperPoster extends StatelessWidget {
  const NewspaperPoster({required this.data, required this.format, super.key});

  final VisionPosterData data;
  final VisionPosterFormat format;

  static const _paper = Color(0xFFEFE7D6);
  static const _ink = Color(0xFF2B2620);
  static const _muted = Color(0xFF6B6255);
  static const _red = Color(0xFF993C1D);

  @override
  Widget build(BuildContext context) {
    final pictures = data.board.pictures
        .take(VisionTemplate.newspaper.maxPictures)
        .toList();
    final lines = data.board.headlines;
    final many = pictures.length > 3;
    final lead = lines.firstOrNull ?? data.title;
    final quote = data.board.firstQuote;
    final serif = AppTextStyles.h1.fontFamily;
    final kicker = context.tr(LocaleKeys.ritualVbNewsKicker).toUpperCase();
    const rule = Divider(color: _ink, thickness: 1, height: 1);

    Widget story(int i) {
      final hasPic = i < pictures.length;
      final text = i < lines.length ? lines[i] : null;
      if (!hasPic && text == null) return const SizedBox();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (hasPic)
            AspectRatio(
              aspectRatio: many ? 1.7 : 1.35,
              child: PosterPicture(
                item: pictures[i],
                photoFile: data.photoFile,
                radius: 0,
              ),
            ),
          const SizedBox(height: 4),
          Text(
            kicker,
            style: const TextStyle(
              fontSize: 8,
              letterSpacing: 1,
              color: _red,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (text != null)
            Text(
              text,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: serif,
                fontSize: 14,
                height: 1.1,
                color: _ink,
                fontWeight: FontWeight.w600,
              ),
            ),
        ],
      );
    }

    return PosterFrame(
      format: format,
      background: const ColoredBox(color: _paper),
      footerColor: _muted,
      minHeight: many ? 620 : 540,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          rule,
          const SizedBox(height: 4),
          Text(
            'The Hesperis Times',
            textAlign: TextAlign.center,
            maxLines: 1,
            style: TextStyle(
              fontFamily: serif,
              fontSize: 30,
              height: 1.1,
              color: _ink,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          rule,
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    context.tr(LocaleKeys.ritualVbNewsEdition),
                    style: const TextStyle(fontSize: 9, color: _muted),
                  ),
                ),
                Text(
                  posterDate(context, DateTime(data.year, 12, 31), 'd MMMM y'),
                  style: const TextStyle(fontSize: 9, color: _muted),
                ),
              ],
            ),
          ),
          rule,
          const SizedBox(height: 10),
          Text(
            kicker,
            style: const TextStyle(
              fontSize: 10,
              letterSpacing: 1.4,
              color: _red,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            lead,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: serif,
              fontSize: 26,
              height: 1.05,
              color: _ink,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (data.info.name != null)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                '— ${data.info.name}',
                style: const TextStyle(fontSize: 10, color: _muted),
              ),
            ),
          const SizedBox(height: 8),
          if (pictures.isNotEmpty)
            Expanded(
              child: PosterPicture(
                item: pictures.first,
                photoFile: data.photoFile,
                radius: 0,
              ),
            )
          else
            const Spacer(),
          const SizedBox(height: 10),
          for (final pair in [
            [1, 2],
            if (many) [3, 4],
          ])
            Padding(
              padding: EdgeInsets.only(top: pair.first == 1 ? 0 : 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 10,
                children: [for (final i in pair) Expanded(child: story(i))],
              ),
            ),
          if (quote != null) ...[
            const SizedBox(height: 8),
            rule,
            const SizedBox(height: 6),
            Text(
              '${context.tr(LocaleKeys.ritualVbNewsQuote)}: “$quote”',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: serif,
                fontStyle: FontStyle.italic,
                fontSize: 13,
                color: _ink,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ── Natal wheel ─────────────────────────────────────────────────────────

/// The user's whole-sign wheel (from the rising sign, else the Sun) with
/// each picture in the house of its category.
class NatalPoster extends StatelessWidget {
  const NatalPoster({required this.data, required this.format, super.key});

  final VisionPosterData data;
  final VisionPosterFormat format;

  static const houseOf = {
    VisionCategory.love: 7,
    VisionCategory.career: 10,
    VisionCategory.money: 2,
    VisionCategory.travel: 9,
  };

  /// Centre angle of house [house] in degrees, counter-clockwise from the
  /// right; house 1 starts on the left (the ascendant).
  static double angleOf(int house) => 180 + (house - 1) * 30 + 15;

  @override
  Widget build(BuildContext context) {
    final info = data.info;
    final first = info.firstHouse ?? ZodiacSign.aries;
    final pictures = data.board.pictures
        .take(VisionTemplate.natal.maxPictures)
        .toList();
    final houses = <int>{for (final p in pictures) houseOf[p.category]!};
    final signs = [
      if (info.sun != null) '☉ ${info.sun!.label(context)}',
      if (info.moon != null) '☽ ${info.moon!.label(context)}',
      if (info.rising != null) '↑ ${info.rising!.label(context)}',
    ];

    return PosterFrame(
      format: format,
      side: 0.05,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            data.title,
            textAlign: TextAlign.center,
            maxLines: 2,
            style: AppTextStyles.h2.copyWith(color: AppColors.textPrimary),
          ),
          if (signs.isNotEmpty)
            Text(
              signs.join('  ·  '),
              textAlign: TextAlign.center,
              style: AppTextStyles.bodySmall.copyWith(color: AppColors.gold),
            ),
          Expanded(
            child: Center(
              child: AspectRatio(
                aspectRatio: 1,
                child: LayoutBuilder(
                  builder: (context, c) => _Wheel(
                    size: c.maxWidth,
                    first: first,
                    sun: info.sun,
                    pictures: pictures,
                    data: data,
                  ),
                ),
              ),
            ),
          ),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 12,
            runSpacing: 4,
            children: [
              for (final c in VisionCategory.values)
                if (houses.contains(houseOf[c]))
                  Text(
                    '${context.tr(LocaleKeys.ritualVbNatalHouse).fill({'n': romanNumeral(houseOf[c]!)})} · ${c.label(context)}',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.textBody,
                    ),
                  ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Wheel extends StatelessWidget {
  const _Wheel({
    required this.size,
    required this.first,
    required this.sun,
    required this.pictures,
    required this.data,
  });

  final double size;
  final ZodiacSign first;
  final ZodiacSign? sun;
  final List<VisionItemModel> pictures;
  final VisionPosterData data;

  Offset _at(double deg, double r) {
    final a = deg * pi / 180;
    final c = size / 2;
    return Offset(c + r * cos(a), c - r * sin(a));
  }

  @override
  Widget build(BuildContext context) {
    final glyphSize = size * 0.055;
    final photo = size * 0.17;
    final perHouse = <int, int>{};
    final placed = <(Offset, VisionItemModel)>[];
    for (final p in pictures) {
      final house = NatalPoster.houseOf[p.category]!;
      final k = perHouse[house] = (perHouse[house] ?? -1) + 1;
      // Several pictures in one house fan out along the ring.
      final shift = const [0.0, -11.0, 11.0][k % 3];
      final r = size * (k < 3 ? 0.29 : 0.21);
      placed.add((_at(NatalPoster.angleOf(house) + shift, r), p));
    }

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(child: CustomPaint(painter: _WheelPainter())),
        for (var h = 1; h <= 12; h++)
          _centered(
            _at(NatalPoster.angleOf(h), size * 0.44),
            glyphSize * 1.4,
            Text(
              ZodiacSign.values[(first.index + h - 1) % 12].glyph,
              textAlign: TextAlign.center,
              style: AppTextStyles.glyph(glyphSize),
            ),
          ),
        for (var h = 1; h <= 12; h++)
          _centered(
            _at(NatalPoster.angleOf(h), size * 0.375),
            size * 0.08,
            Text(
              romanNumeral(h),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: size * 0.026,
                color: AppColors.textTertiary,
              ),
            ),
          ),
        if (sun != null)
          _centered(
            Offset(size / 2, size / 2),
            size * 0.14,
            Text(
              sun!.glyph,
              textAlign: TextAlign.center,
              style: AppTextStyles.glyph(size * 0.09),
            ),
          ),
        for (final (at, item) in placed)
          _centered(
            at,
            photo,
            PosterPicture(
              item: item,
              photoFile: data.photoFile,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.gold, width: 1.4),
            ),
          ),
      ],
    );
  }

  Widget _centered(Offset at, double extent, Widget child) => Positioned(
    left: at.dx - extent / 2,
    top: at.dy - extent / 2,
    width: extent,
    height: extent,
    child: Center(child: child),
  );
}

class _WheelPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    final gold = Paint()
      ..style = PaintingStyle.stroke
      ..color = AppColors.goldDeep
      ..strokeWidth = 1.2;
    final faint = Paint()
      ..style = PaintingStyle.stroke
      ..color = AppColors.lineStrong
      ..strokeWidth = 0.8;
    canvas
      ..drawCircle(c, r * 0.98, gold)
      ..drawCircle(c, r * 0.80, gold)
      ..drawCircle(c, r * 0.30, faint);
    for (var i = 0; i < 12; i++) {
      final a = (180 + i * 30) * pi / 180;
      final dir = Offset(cos(a), -sin(a));
      canvas.drawLine(c + dir * (r * 0.30), c + dir * (r * 0.98), faint);
    }
    // The horizon (ascendant – descendant) a little stronger.
    canvas.drawLine(
      c + Offset(-r * 0.98, 0),
      c + Offset(r * 0.98, 0),
      gold..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(_WheelPainter old) => false;
}
