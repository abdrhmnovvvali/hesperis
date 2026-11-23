import 'package:equatable/equatable.dart';

import '../zodiac.dart';

enum CompatibilityMode { love, friendship, work }

/// Symbolic sun-sign compatibility from elements and the angle between
/// the signs. Real chart-to-chart synastry needs both users' data and
/// lives in the backend.
class CompatibilityResult extends Equatable {
  const CompatibilityResult({
    required this.me,
    required this.partner,
    required this.mode,
    required this.score,
    required this.parts,
  });

  final ZodiacSign me;
  final ZodiacSign partner;
  final CompatibilityMode mode;

  /// 30–97 %.
  final int score;

  /// Four breakdown values (25–98 %) in the order of the mode's labels.
  final List<int> parts;

  /// Key of the element-relationship summary, e.g. `same_water` or
  /// `earth_water` (element names sorted alphabetically).
  String get summaryKey => compatibilitySummaryKey(me, partner);

  @override
  List<Object?> get props => [me, partner, mode, score, parts];
}

String compatibilitySummaryKey(ZodiacSign a, ZodiacSign b) {
  if (a.element == b.element) return 'same_${a.element.name}';
  final names = [a.element.name, b.element.name]..sort();
  return names.join('_');
}

class CompatibilityCalculator {
  const CompatibilityCalculator._();

  /// Base harmony by the number of signs between the two (0–6).
  static const _byDistance = [84, 60, 82, 55, 90, 58, 76];

  static const _modeShift = {
    CompatibilityMode.love: 0,
    CompatibilityMode.friendship: 4,
    CompatibilityMode.work: -4,
  };

  static const _partOffsets = {
    CompatibilityMode.love: [6, -8, -3, 2],
    CompatibilityMode.friendship: [4, 2, -5, -1],
    CompatibilityMode.work: [3, -6, -2, 5],
  };

  /// Element that boosts each breakdown slot (emotion, drive, talk, values).
  static const _partElement = [
    ZodiacElement.water,
    ZodiacElement.fire,
    ZodiacElement.air,
    ZodiacElement.earth,
  ];

  static int distance(ZodiacSign a, ZodiacSign b) {
    final d = (a.index - b.index).abs() % 12;
    return d > 6 ? 12 - d : d;
  }

  static CompatibilityResult compute(
    ZodiacSign me,
    ZodiacSign partner,
    CompatibilityMode mode,
  ) {
    final base = _byDistance[distance(me, partner)];
    final score = (base + _modeShift[mode]! + (me.index + partner.index) % 3)
        .clamp(30, 97);
    final offsets = _partOffsets[mode]!;
    final parts = [
      for (var i = 0; i < 4; i++)
        (score +
                offsets[i] +
                (me.element == _partElement[i] ||
                        partner.element == _partElement[i]
                    ? 5
                    : 0))
            .clamp(25, 98),
    ];
    return CompatibilityResult(
      me: me,
      partner: partner,
      mode: mode,
      score: score,
      parts: parts,
    );
  }
}
