import 'dart:math';

import '../../../../core/astro/zodiac.dart';
import '../../../../core/utils/stable_hash.dart';
import '../../../models/content/horoscope_model.dart';

/// Deterministic sample horoscopes (same sign + period + date → same text)
/// so the app is fully usable before the backend exists. Replaced by a
/// remote data source that returns server-generated readings.
class SampleHoroscopeDataSource {
  HoroscopeModel generate(
    ZodiacSign sign,
    HoroscopePeriod period,
    DateTime date,
    String lang,
  ) {
    final p = _pools[lang] ?? _pools['en']!;
    final anchor = switch (period) {
      HoroscopePeriod.day => DateTime(date.year, date.month, date.day),
      HoroscopePeriod.week => DateTime(
        date.year,
        date.month,
        date.day - date.weekday + 1,
      ),
      HoroscopePeriod.month => DateTime(date.year, date.month),
    };
    final rnd = Random(
      stableHash([
        sign.index,
        period.index,
        anchor.year,
        anchor.month,
        anchor.day,
      ]),
    );
    T pick<T>(List<T> list) => list[rnd.nextInt(list.length)];
    int rating() => 2 + rnd.nextInt(4);
    final color = pick(p.colors);
    final transit = pick(p.transits);

    return HoroscopeModel(
      sign: sign,
      period: period,
      date: anchor,
      summary: pick(p.summaries[period]!),
      love: rating(),
      career: rating(),
      health: rating(),
      energy: rating(),
      luckyColorName: color.$1,
      luckyColor: color.$2,
      luckyNumber: 1 + rnd.nextInt(9),
      luckyTime: pick(const [
        '07:00–09:00',
        '11:00–13:00',
        '15:00–17:00',
        '19:00–21:00',
      ]),
      sections: {
        for (final c in HoroscopeCategory.values)
          c: HoroscopeSection(
            score: 55 + rnd.nextInt(40),
            headline: pick(p.headlines[c]!),
            body: pick(p.bodies[c]!),
          ),
      },
      dos: ([...p.dos]..shuffle(rnd)).take(3).toList(),
      donts: ([...p.donts]..shuffle(rnd)).take(3).toList(),
      transitTitle: transit.$1,
      transitBody: transit.$2,
    );
  }

  static final _pools = <String, _Pool>{
    'az': const _Pool(
      summaries: {
        HoroscopePeriod.day: [
          'Bu gün sözlərin həmişəkindən güclüdür. Uzun müddət dilə gətirmədiyin hissi paylaşmaq üçün uyğun vaxtdır — əvvəlcə dinlə.',
          'Enerjin yüksəkdir, amma tələsmə. Kiçik, ardıcıl addımlar bu gün ən böyük nəticəni verəcək.',
          'Gözlənilməz bir söhbət yeni qapı aça bilər. Maraqlı ol və suallar ver.',
          'Bu gün özünə qayğı prioritetdir. Səni yoran öhdəliklərdən birini sabaha saxla.',
          'İntuisiyan güclüdür — ilk hissinə güvən, sonra məntiqlə yoxla.',
          'Yaradıcılıq dalğası gəlir. Ağlına gələn ideyanı qeyd et, sonra itirmə.',
        ],
        HoroscopePeriod.week: [
          'Həftənin ilk yarısı işdə yeni məsuliyyətlər gətirir. Ay dolduqca emosiyalar güclənir; özünə sakit bir axşam ayır.',
          'Bu həftə münasibətlərdə aydınlıq vaxtıdır. Açıq danış, amma mühakimə etmə.',
          'Planlarını yenidən düzmək üçün yaxşı həftə. Vacib olanı birinci yerə qoy.',
          'Həftə sonuna doğru gözlənilməz bir xəbər əhvalını qaldıracaq.',
        ],
        HoroscopePeriod.month: [
          'Bu ay şəxsi güc yüksəkdir. Ayın ortasında başlanan layihələr növbəti ay bəhrə verəcək.',
          'Ay boyu münasibətlər ön plandadır — köhnə bağları yenidən canlandır.',
          'Maliyyə məsələlərində səbirli ol; ayın sonunda vəziyyət aydınlaşacaq.',
          'Daxili dünyana dönmək və enerjini yığmaq ayıdır. Az, amma keyfiyyətli.',
        ],
      },
      headlines: {
        HoroscopeCategory.general: [
          'Sözlərin güc qazanır',
          'Səbirlə irəli',
          'Yeni qapılar açılır',
          'İçəri dönmək vaxtı',
        ],
        HoroscopeCategory.love: [
          'Yaxınlıq üçün açıq qapı',
          'Səmimiyyət yaxınlaşdırır',
          'Köhnə hisslər oyanır',
          'Dinləmək danışmaqdan güclüdür',
        ],
        HoroscopeCategory.career: [
          'Detallara diqqət',
          'Təşəbbüs göstər',
          'Komanda işi önə çıxır',
          'Planı yenidən qur',
        ],
        HoroscopeCategory.money: [
          'Səbirli qənaət',
          'Kiçik sürpriz gəlir',
          'Böyük xərcləri təxirə sal',
          'Dəyərini bil',
        ],
        HoroscopeCategory.health: [
          'Bədənini dinlə',
          'Ritm tap',
          'Su və yuxu',
          'Hərəkət et',
        ],
      },
      bodies: {
        HoroscopeCategory.general: [
          'Ay dolmağa yaxınlaşdıqca içindəki hisslər üzə çıxır. Söhbətlərdə səmimi ol, amma qərar verməyə tələsmə.',
          'Bu gün diqqətini bir işə yönəlt. Səpələnmiş enerji səni yorar, fokus isə güc verər.',
        ],
        HoroscopeCategory.love: [
          'Münasibətdə uzun müddət deyilməyən bir söz üzə çıxa bilər. Dinləmək danışmaqdan daha çox yaxınlaşdıracaq.',
          'Subaylar üçün tanış mühitdə maraqlı bir görüş mümkündür. Cəsarətli ol.',
        ],
        HoroscopeCategory.career: [
          'Yazışmaları iki dəfə yoxla. Yeni müqavilə əvəzinə mövcud işləri tamamlamağa fokuslan.',
          'Fikirlərini səsləndirmək üçün uyğun gündür — rəhbərlik səni eşidəcək.',
        ],
        HoroscopeCategory.money: [
          'Ani alış-veriş istəyi güclü ola bilər. Böyük xərcləri həftə sonuna saxla.',
          'Kiçik gəlir sürprizi mümkündür; onu ağılla yönləndir.',
        ],
        HoroscopeCategory.health: [
          'Enerji yüksəkdir, amma emosional yorğunluq hiss oluna bilər. Axşam isti duş sakitləşdirəcək.',
          'Gün ərzində qısa gəzintilər və bol su — bədənin minnətdar olacaq.',
        ],
      },
      dos: [
        'Səmimi danış',
        'Yaradıcı iş',
        'Erkən yat',
        'Gəzintiyə çıx',
        'Dostuna zəng et',
        'Jurnal yaz',
        'Planını yaz',
        'Su iç',
        'Nəfəs al',
        'Kitab oxu',
      ],
      donts: [
        'Ani qərarlar',
        'Böyük xərclər',
        'Köhnə mübahisə',
        'Gec yatmaq',
        'Dedi-qodu',
        'Özünü müqayisə',
        'Tələskənlik',
        'Həddən çox iş',
      ],
      colors: [
        ('Bənövşəyi', 0xFF6B53B8),
        ('Qızılı', 0xFFE6C98A),
        ('Lavanda', 0xFFC9B8F0),
        ('Zümrüd', 0xFF3BA37A),
        ('Gümüşü', 0xFFC8C8D8),
      ],
      transits: [
        ('Venera Oğlaqda', 'Ünsiyyətdə yumşaqlıq və ciddilik bir yerdə'),
        (
          'Merkuri retroqradda',
          'Yazışmaları yoxla, köhnə dostlar yada düşə bilər',
        ),
        ('Mars Şirdə', 'Cəsarət və təşəbbüs artır'),
        ('Ay Buğada', 'Rahatlıq və sabitlik ehtiyacı'),
      ],
    ),
    'en': const _Pool(
      summaries: {
        HoroscopePeriod.day: [
          'Your words carry extra weight today. It\'s a good time to share a feeling you\'ve kept to yourself — listen first.',
          'Your energy is high, but don\'t rush. Small, steady steps bring the biggest results today.',
          'An unexpected conversation may open a new door. Stay curious and ask questions.',
          'Self-care is the priority today. Move one draining task to tomorrow.',
          'Your intuition is strong — trust your first feeling, then check it with logic.',
          'A wave of creativity is coming. Write down the idea before it slips away.',
        ],
        HoroscopePeriod.week: [
          'The first half of the week brings new responsibilities at work. As the Moon grows, so do emotions; save a quiet evening for yourself.',
          'This week is about clarity in relationships. Speak openly, without judgement.',
          'A good week to rearrange your plans. Put what matters first.',
          'Toward the weekend, unexpected news will lift your mood.',
        ],
        HoroscopePeriod.month: [
          'Personal power is high this month. Projects started mid-month bear fruit next month.',
          'Relationships take centre stage — revive old connections.',
          'Be patient with money matters; things clear up by month\'s end.',
          'A month to turn inward and gather energy. Less, but better.',
        ],
      },
      headlines: {
        HoroscopeCategory.general: [
          'Your words gain power',
          'Forward, patiently',
          'New doors open',
          'Time to turn inward',
        ],
        HoroscopeCategory.love: [
          'An open door to closeness',
          'Sincerity brings you closer',
          'Old feelings awaken',
          'Listening beats talking',
        ],
        HoroscopeCategory.career: [
          'Mind the details',
          'Take the initiative',
          'Teamwork shines',
          'Rebuild the plan',
        ],
        HoroscopeCategory.money: [
          'Patient saving',
          'A small surprise',
          'Postpone big spending',
          'Know your worth',
        ],
        HoroscopeCategory.health: [
          'Listen to your body',
          'Find your rhythm',
          'Water and sleep',
          'Keep moving',
        ],
      },
      bodies: {
        HoroscopeCategory.general: [
          'As the Moon grows, your feelings surface. Be sincere in conversations, but don\'t rush decisions.',
          'Focus on one thing today. Scattered energy tires you; focus gives you strength.',
        ],
        HoroscopeCategory.love: [
          'Something long unsaid may surface in your relationship. Listening will bring you closer than talking.',
          'Singles may meet someone interesting in a familiar place. Be brave.',
        ],
        HoroscopeCategory.career: [
          'Double-check your messages. Focus on finishing current work rather than signing anything new.',
          'A good day to voice your ideas — leadership will hear you.',
        ],
        HoroscopeCategory.money: [
          'The urge to impulse-buy may be strong. Save big purchases for the weekend.',
          'A small income surprise is possible; direct it wisely.',
        ],
        HoroscopeCategory.health: [
          'Energy is high, but emotional fatigue may show. A warm shower in the evening will calm you.',
          'Short walks and plenty of water through the day — your body will thank you.',
        ],
      },
      dos: [
        'Speak sincerely',
        'Creative work',
        'Sleep early',
        'Take a walk',
        'Call a friend',
        'Journal',
        'Write your plan',
        'Drink water',
        'Breathe',
        'Read',
      ],
      donts: [
        'Snap decisions',
        'Big purchases',
        'Old arguments',
        'Late nights',
        'Gossip',
        'Comparing yourself',
        'Rushing',
        'Overworking',
      ],
      colors: [
        ('Violet', 0xFF6B53B8),
        ('Gold', 0xFFE6C98A),
        ('Lavender', 0xFFC9B8F0),
        ('Emerald', 0xFF3BA37A),
        ('Silver', 0xFFC8C8D8),
      ],
      transits: [
        (
          'Venus in Capricorn',
          'Softness and seriousness together in communication',
        ),
        (
          'Mercury retrograde',
          'Re-check messages; old friends may come to mind',
        ),
        ('Mars in Leo', 'Courage and initiative rise'),
        ('Moon in Taurus', 'A need for comfort and stability'),
      ],
    ),
  };
}

class _Pool {
  const _Pool({
    required this.summaries,
    required this.headlines,
    required this.bodies,
    required this.dos,
    required this.donts,
    required this.colors,
    required this.transits,
  });

  final Map<HoroscopePeriod, List<String>> summaries;
  final Map<HoroscopeCategory, List<String>> headlines;
  final Map<HoroscopeCategory, List<String>> bodies;
  final List<String> dos;
  final List<String> donts;
  final List<(String, int)> colors;
  final List<(String, String)> transits;
}
