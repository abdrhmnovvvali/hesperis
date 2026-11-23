// Markup is assembled from many small fragments; `+` reads clearer here.
// ignore_for_file: prefer_interpolation_to_compose_strings

import 'dart:math' as math;

import 'package:flutter/painting.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../data/models/content/tarot_card_model.dart';

/// Line-art motifs for card faces, as SVG markup in a 96×110 viewBox
/// (same canvas as the design's card art). Built once per card and cached.
class TarotCardArt {
  const TarotCardArt._();

  static final Map<String, String> _cache = {};

  /// Full SVG document for [card]'s motif. [muted] greys it out (locked).
  static String svg(TarotCardModel card, {bool muted = false}) =>
      _cache['${card.id}_$muted'] ??= _doc(
        card.isMajor ? _major(card.number) : _minor(card.suit!, card.number),
        muted: muted,
      );

  /// Crescent moon emblem for card backs and empty slots (64×64 viewBox).
  static String moonEmblem({bool rings = true}) {
    final g = _hex(AppColors.gold);
    final dots = StringBuffer();
    if (rings) {
      for (var i = 0; i < 24; i++) {
        final a = i * math.pi * 2 / 24;
        dots.write(
          '<circle cx="${_n(32 + 20 * math.cos(a))}" '
          'cy="${_n(32 + 20 * math.sin(a))}" r="0.7" fill="$g" '
          'fill-opacity="0.45"/>',
        );
      }
    }
    return '<svg viewBox="0 0 64 64" xmlns="http://www.w3.org/2000/svg">'
        '${rings ? '<circle cx="32" cy="32" r="28" fill="none" stroke="$g" stroke-opacity="0.5"/>' : ''}'
        '$dots'
        '<path d="M40 14a20 20 0 1 0 10 24A16 16 0 0 1 40 14z" fill="$g"/>'
        '</svg>';
  }

  // ── helpers ──────────────────────────────────────────────────────────

  static String _hex(Color c) =>
      '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

  static String _n(double v) => v.toStringAsFixed(1);

  static String get _g => _hex(AppColors.gold);
  static String get _l => _hex(AppColors.lavender);
  static String get _w => _hex(AppColors.textPrimary);

  static String _doc(String body, {required bool muted}) {
    final content = muted
        ? body
              .replaceAll(_g, _hex(AppColors.lineStrong))
              .replaceAll(_l, _hex(AppColors.lineStrong))
              .replaceAll(_w, _hex(AppColors.lineStrong))
        : body;
    return '<svg viewBox="0 0 96 110" xmlns="http://www.w3.org/2000/svg">'
        '$content</svg>';
  }

  static String _stroke(
    String d, {
    String? color,
    double w = 2,
    double o = 1,
  }) =>
      '<path d="$d" fill="none" stroke="${color ?? _g}" stroke-width="$w" '
      'stroke-opacity="$o" stroke-linecap="round" stroke-linejoin="round"/>';

  static String _fill(String d, {String? color, double o = 1}) =>
      '<path d="$d" fill="${color ?? _g}" fill-opacity="$o"/>';

  static String _circle(
    double cx,
    double cy,
    double r, {
    String? fill,
    String? stroke,
    double o = 1,
    double w = 2,
  }) =>
      '<circle cx="${_n(cx)}" cy="${_n(cy)}" r="${_n(r)}" '
      'fill="${fill ?? 'none'}" fill-opacity="${fill == null ? 1 : o}" '
      'stroke="${stroke ?? 'none'}" stroke-width="$w" '
      'stroke-opacity="${stroke == null ? 1 : o}"/>';

  static String _glow([double cy = 44]) =>
      _circle(48, cy, 24, fill: _g, o: 0.1);

  static String _sparkle(double x, double y, double s, {String? color}) =>
      _fill(
        'M${_n(x)} ${_n(y - s)}l${_n(s * .3)} ${_n(s * .7)} ${_n(s * .7)} '
        '${_n(s * .3)}-${_n(s * .7)} ${_n(s * .3)}-${_n(s * .3)} ${_n(s * .7)}'
        '-${_n(s * .3)}-${_n(s * .7)}-${_n(s * .7)}-${_n(s * .3)} '
        '${_n(s * .7)}-${_n(s * .3)}z',
        color: color ?? _l,
      );

  static String _waves([double y = 94]) =>
      _stroke('M10 ${_n(y)}c12-10 26-10 38 0s26 10 38 0', color: _l, w: 1.5) +
      _stroke(
        'M10 ${_n(y + 8)}c12-10 26-10 38 0s26 10 38 0',
        color: _l,
        w: 1.5,
        o: 0.45,
      );

  static String _starPolygon(
    double cx,
    double cy,
    double r, {
    bool inverted = false,
  }) {
    final pts = <String>[];
    for (var i = 0; i < 5; i++) {
      final a = -math.pi / 2 + (inverted ? math.pi : 0) + i * 4 * math.pi / 5;
      pts.add('${_n(cx + r * math.cos(a))} ${_n(cy + r * math.sin(a))}');
    }
    return 'M${pts.join('L')}z';
  }

  /// [count] rays between radii [r1] and [r2]; a full circle by default,
  /// or evenly spread over the arc [from]–[to] (inclusive ends).
  static String _rays(
    double cx,
    double cy,
    double r1,
    double r2,
    int count, {
    double? from,
    double? to,
  }) {
    final b = StringBuffer();
    for (var i = 0; i < count; i++) {
      final a = from == null || to == null
          ? i * 2 * math.pi / count
          : from + (to - from) * i / (count - 1);
      b.write(
        'M${_n(cx + r1 * math.cos(a))} ${_n(cy + r1 * math.sin(a))}'
        'L${_n(cx + r2 * math.cos(a))} ${_n(cy + r2 * math.sin(a))}',
      );
    }
    return b.toString();
  }

  static String _dots() =>
      _circle(16, 16, 1.6, fill: _w) +
      _circle(82, 12, 1.6, fill: _w) +
      _circle(84, 60, 1.2, fill: _w) +
      _circle(12, 64, 1.2, fill: _w);

  // ── Major arcana ─────────────────────────────────────────────────────

  static String _major(int n) => switch (n) {
    // The Fool — sun rising over the open road.
    0 =>
      _glow(50) +
          _stroke('M24 62a24 24 0 0 1 48 0') +
          _stroke(
            _rays(48, 62, 30, 38, 7, from: math.pi, to: 2 * math.pi),
            w: 1.5,
          ) +
          _stroke('M10 62h76', color: _l, w: 1.5) +
          _stroke('M48 62L30 104M48 62l18 42', color: _l, w: 1.2, o: .6) +
          _sparkle(74, 24, 6),
    // The Magician — lemniscate over a raised wand.
    1 =>
      _glow(30) +
          _stroke(
            'M30 30c0-9 12-9 18 0s18 9 18 0-12-9-18 0-18 9-18 0z',
            w: 2.5,
          ) +
          _stroke('M48 50v48', color: _l) +
          _sparkle(48, 54, 7, color: _g) +
          _dots(),
    // The High Priestess — crescent between two pillars.
    2 =>
      _glow() +
          '<g transform="translate(16 14)">'
              '${_fill('M40 14a20 20 0 1 0 10 24A16 16 0 0 1 40 14z')}</g>' +
          _stroke('M12 20v80M84 20v80', color: _l, w: 3) +
          _stroke('M8 20h8M80 20h8M8 100h8M80 100h8', color: _l, w: 1.5) +
          _stroke('M30 92h36', w: 1.5, o: .6),
    // The Empress — Venus sign among wheat.
    3 =>
      _glow(40) +
          _circle(48, 40, 15, stroke: _g, w: 2.5) +
          _stroke('M48 55v26M38 68h20', w: 2.5) +
          _stroke(
            'M18 100c4-14 4-22 0-30M78 100c-4-14-4-22 0-30',
            color: _l,
            w: 1.5,
          ) +
          _dots(),
    // The Emperor — crown above a throne.
    4 =>
      _glow(46) +
          _stroke('M24 66l4-30 12 16 8-22 8 22 12-16 4 30z', w: 2.2) +
          _circle(48, 26, 2.5, fill: _g) +
          _stroke('M22 76h52M28 76v22M68 76v22M22 98h52', color: _l, w: 1.5),
    // The Hierophant — triple cross and keys.
    5 =>
      _glow(40) +
          _stroke('M48 14v74M36 28h24M32 40h32M28 52h40', w: 2.2) +
          _stroke('M28 98l14-14M68 98L54 84', color: _l, w: 1.5) +
          _circle(26, 100, 3, stroke: _l, w: 1.5) +
          _circle(70, 100, 3, stroke: _l, w: 1.5),
    // The Lovers — two joined circles under a heart.
    6 =>
      _glow(58) +
          _circle(38, 62, 18, stroke: _g) +
          _circle(58, 62, 18, stroke: _l) +
          _fill(
            'M48 34s-10-6-10-13a5 5 0 0 1 10-2 5 5 0 0 1 10 2c0 7-10 13-10 13z',
          ) +
          _sparkle(18, 22, 5) +
          _sparkle(80, 96, 5),
    // The Chariot — star over a canopy and two wheels.
    7 =>
      _glow(36) +
          _fill(_starPolygon(48, 28, 12)) +
          _stroke('M26 50h44v26H26z', color: _l) +
          _circle(32, 88, 9, stroke: _g) +
          _circle(64, 88, 9, stroke: _g) +
          _stroke('M32 88h.1M64 88h.1', w: 3),
    // Strength — lemniscate above a lion's sun-mane.
    8 =>
      _glow(66) +
          _stroke('M34 22c0-7 7-7 14 0s14 7 14 0-7-7-14 0-14 7-14 0z') +
          _circle(48, 66, 14, stroke: _g, w: 2.2) +
          _stroke(_rays(48, 66, 19, 27, 12), color: _l, w: 1.5) +
          _dots(),
    // The Hermit — lantern with a star inside.
    9 =>
      _glow(58) +
          _stroke('M48 18v14M40 32h16', color: _l, w: 1.5) +
          _stroke('M48 32l18 10v28L48 80 30 70V42z') +
          _fill(_starPolygon(48, 57, 9)) +
          _stroke('M30 100c10-8 26-8 36 0', color: _l, w: 1.5, o: .6),
    // Wheel of Fortune.
    10 =>
      _glow(55) +
          _circle(48, 55, 30, stroke: _g) +
          _circle(48, 55, 10, stroke: _l) +
          _stroke(_rays(48, 55, 10, 30, 8), w: 1.5) +
          _circle(48, 55, 3, fill: _g),
    // Justice — balanced scales.
    11 =>
      _glow(36) +
          _stroke('M48 16v78M36 94h24M22 32h52', w: 2.2) +
          _stroke('M22 32l-10 24h20zM74 32l-10 24h20z', color: _l, w: 1.5) +
          _circle(48, 16, 3, fill: _g),
    // The Hanged Man — inverted triangle under a beam.
    12 =>
      _glow(60) +
          _stroke('M18 18h60M48 18v18', color: _l) +
          _stroke('M28 46h40L48 84z', w: 2.2) +
          _circle(48, 92, 6, stroke: _g, w: 1.5) +
          _stroke(_rays(48, 92, 9, 14, 8), w: 1.2, o: .6),
    // Death — the rose of transformation.
    13 =>
      _glow(46) +
          [
            for (var i = 0; i < 5; i++)
              '<ellipse cx="48" cy="34" rx="8" ry="13" fill="none" '
                  'stroke="$_g" stroke-width="1.8" '
                  'transform="rotate(${i * 72} 48 46)"/>',
          ].join() +
          _circle(48, 46, 5, fill: _g) +
          _stroke(
            'M48 70v30M48 86c-6-4-12-4-16 0M48 92c6-4 12-4 16 0',
            color: _l,
            w: 1.5,
          ),
    // Temperance — water poured between two cups.
    14 =>
      _glow(55) +
          _stroke('M18 30h22l-4 18H22zM56 64h22l-4 18H60z') +
          _stroke('M36 36c18 4 26 14 30 28', color: _l, w: 1.8) +
          _stroke('M30 98l18-14 18 14', w: 1.5, o: .6) +
          _sparkle(76, 24, 5),
    // The Devil — inverted pentagram in a circle.
    15 =>
      _glow(52) +
          _circle(48, 52, 30, stroke: _l, w: 1.5) +
          _stroke(_starPolygon(48, 52, 28, inverted: true)) +
          _stroke('M30 96h36', color: _l, w: 1.5, o: .6),
    // The Tower — struck by lightning.
    16 =>
      _glow(40) +
          _stroke('M36 38h24v62H36zM32 38l4-10h24l4 10', color: _l, w: 1.8) +
          _stroke('M44 60h8v12h-8z', color: _l, w: 1.2) +
          _fill('M58 8L44 30h10l-8 20 18-26H54z') +
          _dots(),
    // The Star (design reference).
    17 =>
      _circle(48, 32, 22, fill: _g, o: 0.12) +
          _fill('M48 8l6 18 18 6-18 6-6 18-6-18-18-6 18-6z') +
          _sparkle(22, 57, 7) +
          _sparkle(76, 53, 7) +
          _dots() +
          _waves(90),
    // The Moon — crescent over water with falling drops.
    18 =>
      _glow(36) +
          '<g transform="translate(16 6)">'
              '${_fill('M40 14a20 20 0 1 0 10 24A16 16 0 0 1 40 14z')}</g>' +
          _circle(34, 66, 1.8, fill: _l) +
          _circle(48, 72, 1.8, fill: _l) +
          _circle(62, 66, 1.8, fill: _l) +
          _stroke('M14 92V64h8v28M74 92V64h8v28', color: _l, w: 1.2, o: .6) +
          _waves(),
    // The Sun.
    19 =>
      _glow(48) +
          _circle(48, 48, 14, fill: _g) +
          _stroke(_rays(48, 48, 20, 30, 12)) +
          _dots() +
          _waves(92),
    // Judgement — the trumpet's call from above.
    20 =>
      _glow(30) +
          _stroke(_rays(48, 18, 6, 22, 10), color: _l, w: 1.2, o: .7) +
          _stroke('M30 52l30-14v20z') +
          _stroke('M60 38c6 0 10 4 10 10s-4 10-10 10', w: 1.5) +
          _stroke('M24 98v-18h14v18M58 98v-18h14v18', color: _l, w: 1.5),
    // The World — the wreath and four corners.
    _ =>
      _glow(55) +
          '<ellipse cx="48" cy="55" rx="22" ry="34" fill="none" '
              'stroke="$_g" stroke-width="2.2"/>' +
          '<ellipse cx="48" cy="55" rx="16" ry="28" fill="none" '
              'stroke="$_l" stroke-width="1" stroke-opacity="0.6"/>' +
          _sparkle(14, 16, 5) +
          _sparkle(82, 16, 5) +
          _sparkle(14, 96, 5) +
          _sparkle(82, 96, 5) +
          _circle(48, 55, 3, fill: _g),
  };

  // ── Minor arcana ─────────────────────────────────────────────────────

  static String _minor(TarotSuit suit, int number) {
    final emblem = switch (suit) {
      TarotSuit.cups =>
        _stroke('M30 24h36c0 20-8 30-18 30S30 44 30 24z', w: 2.2) +
            _stroke('M48 54v16M36 74h24', w: 2.2) +
            _stroke('M36 32c4 4 20 4 24 0', color: _l, w: 1.2),
      TarotSuit.swords =>
        _stroke('M48 12l5 9v45h-10V21z') +
            _stroke('M34 66h28M48 66v12', w: 2.2) +
            _circle(48, 82, 3.5, stroke: _l, w: 1.6),
      TarotSuit.wands =>
        _stroke('M36 86L62 14', w: 2.6) +
            '<ellipse cx="45" cy="44" rx="3" ry="7" fill="$_l" '
                'transform="rotate(-40 45 44)"/>' +
            '<ellipse cx="58" cy="54" rx="3" ry="7" fill="$_l" '
                'transform="rotate(40 58 54)"/>' +
            '<ellipse cx="52" cy="26" rx="3" ry="6" fill="$_l" '
                'transform="rotate(30 52 26)"/>',
      TarotSuit.pentacles =>
        _circle(48, 46, 24, stroke: _g, w: 2.2) +
            _stroke(_starPolygon(48, 46, 19), color: _l, w: 1.6),
    };

    final extra = StringBuffer();
    if (number == 1) {
      extra.write(_stroke(_rays(48, 46, 30, 36, 12), w: 1.2, o: .5));
    } else if (number <= 10) {
      // Pips: one dot per rank under the emblem.
      final count = number;
      const gap = 7.0;
      final start = 48 - (count - 1) * gap / 2;
      for (var i = 0; i < count; i++) {
        extra.write(_circle(start + i * gap, 100, 2, fill: _g, o: 0.85));
      }
    } else {
      // Court cards: a small crown.
      extra.write(
        _stroke('M38 104l2-10 5 5 3-8 3 8 5-5 2 10z', color: _l, w: 1.4),
      );
    }
    return _glow(46) + emblem + extra.toString();
  }
}
