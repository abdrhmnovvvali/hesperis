import 'package:equatable/equatable.dart';

import '../../../core/astro/numerology.dart';

/// A short-meaning pair for one number tile (Personal year 8 · Power…).
class NumberMeaning extends Equatable {
  const NumberMeaning(this.value, this.keyword);

  final int value;
  final String keyword;

  @override
  List<Object?> get props => [value, keyword];
}

/// Everything the Numerology screen shows for one person and day.
class NumerologyReading extends Equatable {
  const NumerologyReading({
    required this.lifePath,
    required this.breakdown,
    required this.title,
    required this.strengths,
    required this.year,
    required this.personalYear,
    required this.birthday,
    required this.personalDay,
  });

  final LifePath lifePath;

  /// "1+4+1+1+1+9+9+7 = 33 → 6".
  final String breakdown;
  final String title;
  final List<String> strengths;

  /// Calendar year the personal year refers to.
  final int year;
  final NumberMeaning personalYear;
  final NumberMeaning birthday;
  final NumberMeaning personalDay;

  @override
  List<Object?> get props => [
    lifePath.total,
    breakdown,
    title,
    year,
    personalYear,
    birthday,
    personalDay,
  ];
}
