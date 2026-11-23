/// Western tropical zodiac. Pure Dart — runs on device.
enum ZodiacElement { fire, earth, air, water }

enum ZodiacSign {
  aries('♈', ZodiacElement.fire, 3, 21),
  taurus('♉', ZodiacElement.earth, 4, 20),
  gemini('♊', ZodiacElement.air, 5, 21),
  cancer('♋', ZodiacElement.water, 6, 21),
  leo('♌', ZodiacElement.fire, 7, 23),
  virgo('♍', ZodiacElement.earth, 8, 23),
  libra('♎', ZodiacElement.air, 9, 23),
  scorpio('♏', ZodiacElement.water, 10, 24),
  sagittarius('♐', ZodiacElement.fire, 11, 23),
  capricorn('♑', ZodiacElement.earth, 12, 22),
  aquarius('♒', ZodiacElement.air, 1, 20),
  pisces('♓', ZodiacElement.water, 2, 19);

  const ZodiacSign(this._glyph, this.element, this.startMonth, this.startDay);

  final String _glyph;
  final ZodiacElement element;
  final int startMonth;
  final int startDay;

  /// Glyph forced to text presentation (no emoji).
  String get glyph => '$_glyph︎';

  /// Sun sign for a calendar date (cusp days use the common boundaries).
  static ZodiacSign fromDate(DateTime date) {
    final md = date.month * 100 + date.day;
    var result = capricorn;
    for (final sign in _byCalendar) {
      if (md >= sign.startMonth * 100 + sign.startDay) result = sign;
    }
    return result;
  }

  static const _byCalendar = [
    aquarius,
    pisces,
    aries,
    taurus,
    gemini,
    cancer,
    leo,
    virgo,
    libra,
    scorpio,
    sagittarius,
    capricorn,
  ];

  /// Sign for an ecliptic longitude in degrees (0° = Aries).
  static ZodiacSign fromLongitude(double degrees) =>
      values[((degrees % 360) ~/ 30) % 12];
}
