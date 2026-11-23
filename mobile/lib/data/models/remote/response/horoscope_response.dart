import '../../../../core/astro/zodiac.dart';
import '../../content/horoscope_model.dart';

/// Maps `GET /horoscopes/:sign` JSON onto the app's [HoroscopeModel].
class HoroscopeResponse {
  const HoroscopeResponse._();

  static HoroscopeModel parse(Map<String, dynamic> json) {
    final ratings = json['ratings'] as Map<String, dynamic>;
    final lucky = json['lucky'] as Map<String, dynamic>;
    final sections = json['sections'] as Map<String, dynamic>;
    final transit = json['transit'] as Map<String, dynamic>;

    return HoroscopeModel(
      sign: ZodiacSign.values.byName(json['sign'] as String),
      period: HoroscopePeriod.values.byName(json['period'] as String),
      date: DateTime.parse(json['periodStart'] as String),
      summary: json['summary'] as String,
      love: ratings['love'] as int,
      career: ratings['career'] as int,
      health: ratings['health'] as int,
      energy: ratings['energy'] as int,
      luckyColorName: lucky['colorName'] as String,
      luckyColor: _hexToArgb(lucky['color'] as String),
      luckyNumber: lucky['number'] as int,
      luckyTime: lucky['time'] as String,
      sections: {
        for (final c in HoroscopeCategory.values)
          if (sections[c.name] case final Map<String, dynamic> s)
            c: HoroscopeSection(
              score: s['score'] as int,
              headline: s['headline'] as String,
              body: s['body'] as String,
            ),
      },
      dos: (json['dos'] as List).cast<String>(),
      donts: (json['donts'] as List).cast<String>(),
      transitTitle: transit['title'] as String,
      transitBody: transit['body'] as String,
    );
  }

  /// "#6B53B8" → 0xFF6B53B8.
  static int _hexToArgb(String hex) =>
      0xFF000000 | int.parse(hex.replaceFirst('#', ''), radix: 16);
}
