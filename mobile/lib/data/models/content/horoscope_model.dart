import 'package:equatable/equatable.dart';

import '../../../core/astro/zodiac.dart';

enum HoroscopePeriod { day, week, month }

enum HoroscopeCategory { general, love, career, money, health }

class HoroscopeSection extends Equatable {
  const HoroscopeSection({
    required this.score,
    required this.headline,
    required this.body,
  });

  /// 0–100 energy for this area.
  final int score;
  final String headline;
  final String body;

  @override
  List<Object?> get props => [score, headline, body];
}

/// A horoscope reading for one sign and period.
/// Source today: on-device sample generator; later `GET /horoscopes/...`.
class HoroscopeModel extends Equatable {
  const HoroscopeModel({
    required this.sign,
    required this.period,
    required this.date,
    required this.summary,
    required this.love,
    required this.career,
    required this.health,
    required this.energy,
    required this.luckyColorName,
    required this.luckyColor,
    required this.luckyNumber,
    required this.luckyTime,
    required this.sections,
    required this.dos,
    required this.donts,
    required this.transitTitle,
    required this.transitBody,
  });

  final ZodiacSign sign;
  final HoroscopePeriod period;
  final DateTime date;
  final String summary;

  /// 1–5 ratings.
  final int love;
  final int career;
  final int health;
  final int energy;

  final String luckyColorName;

  /// ARGB, e.g. 0xFF6B53B8.
  final int luckyColor;
  final int luckyNumber;
  final String luckyTime;
  final Map<HoroscopeCategory, HoroscopeSection> sections;
  final List<String> dos;
  final List<String> donts;
  final String transitTitle;
  final String transitBody;

  @override
  List<Object?> get props => [sign, period, date, summary];
}
