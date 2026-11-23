/// Bundled numerology copy: life-path titles and strengths, short number
/// keywords and angel-number meanings. Falls back to English for missing
/// languages. Could move to a bundled JSON / backend content later.
class NumerologyContentDataSource {
  /// Angel numbers shown in the picker (666 is left out on purpose, as in
  /// the design).
  static const angelNumbers = [111, 222, 333, 444, 555, 777, 888, 999];

  String lifePathTitle(int number, String lang) =>
      _pick(_titles, lang)[_index(number)];

  List<String> strengths(int number, String lang) =>
      _pick(_strengths, lang)[_index(number)];

  /// Short theme for a 1–9 number ("Freedom, curiosity").
  String keyword(int number, String lang) =>
      _pick(_keywords, lang)[_index(number)];

  /// (title, meaning) for one of [angelNumbers].
  (String, String) angel(int number, String lang) {
    final map = _angels[lang] ?? _angels['en']!;
    return map[number] ?? _angels['en']![number]!;
  }

  static int _index(int n) => (n.clamp(1, 9)) - 1;

  static T _pick<T>(Map<String, T> byLang, String lang) =>
      byLang[lang] ?? byLang['en'] as T;

  static const _titles = {
    'az': [
      'Lider, öncül',
      'Diplomat, sülhməramlı',
      'Yaradıcı, ifadəçi',
      'Qurucu, etibarlı',
      'Azad ruh, kəşfçi',
      'Qayğıkeş, şəfaverən',
      'Axtarışçı, müdrik',
      'Güc və bolluq ustası',
      'Humanist, müdrik ruh',
    ],
    'en': [
      'The leader, pioneer',
      'The diplomat, peacemaker',
      'The creative voice',
      'The builder, steady one',
      'The free spirit, explorer',
      'The nurturer, healer',
      'The seeker, sage',
      'The powerhouse, achiever',
      'The humanitarian, old soul',
    ],
    'ru': [
      'Лидер, первопроходец',
      'Дипломат, миротворец',
      'Творец, рассказчик',
      'Строитель, опора',
      'Свободный дух, исследователь',
      'Заботливый целитель',
      'Искатель, мудрец',
      'Мастер силы и изобилия',
      'Гуманист, мудрая душа',
    ],
    'tr': [
      'Lider, öncü',
      'Diplomat, barışçı',
      'Yaratıcı, ifade eden',
      'Kurucu, güvenilir',
      'Özgür ruh, kâşif',
      'Şefkatli, şifacı',
      'Arayıcı, bilge',
      'Güç ve bolluk ustası',
      'Hümanist, bilge ruh',
    ],
  };

  static const _keywords = {
    'az': [
      'Başlanğıc, iradə',
      'Əməkdaşlıq, səbir',
      'Yaradıcılıq, sevinc',
      'Nizam, zəhmət',
      'Azadlıq, maraq',
      'Ailə, qayğı',
      'Daxili səs, sükut',
      'Güc və nailiyyət',
      'Tamamlanma, buraxmaq',
    ],
    'en': [
      'New starts, will',
      'Partnership, patience',
      'Creativity, joy',
      'Structure, effort',
      'Freedom, curiosity',
      'Home, care',
      'Inner voice, quiet',
      'Power, achievement',
      'Completion, release',
    ],
    'ru': [
      'Начала, воля',
      'Партнёрство, терпение',
      'Творчество, радость',
      'Порядок, труд',
      'Свобода, любопытство',
      'Дом, забота',
      'Внутренний голос, тишина',
      'Сила и достижения',
      'Завершение, отпускание',
    ],
    'tr': [
      'Başlangıç, irade',
      'İş birliği, sabır',
      'Yaratıcılık, neşe',
      'Düzen, emek',
      'Özgürlük, merak',
      'Aile, şefkat',
      'İç ses, sessizlik',
      'Güç ve başarı',
      'Tamamlanma, bırakma',
    ],
  };

  static const _strengths = {
    'az': [
      ['Cəsarət', 'Müstəqillik', 'Təşəbbüs', 'Liderlik'],
      ['Empatiya', 'Diplomatiya', 'Səbir', 'Əməkdaşlıq'],
      ['Yaradıcılıq', 'Ünsiyyət', 'Optimizm', 'Yumor'],
      ['Nizam', 'Dözüm', 'Sədaqət', 'Praktiklik'],
      ['Uyğunlaşma', 'Maraq', 'Cəsarət', 'Azadlıq'],
      ['Empatiya', 'Məsuliyyət', 'Estetik duyğu', 'Qoruyuculuq'],
      ['İntuisiya', 'Analiz', 'Dərinlik', 'Müdriklik'],
      ['İddia', 'Təşkilatçılıq', 'Qətiyyət', 'Bolluq'],
      ['Mərhəmət', 'Səxavət', 'İdealizm', 'Bağışlama'],
    ],
    'en': [
      ['Courage', 'Independence', 'Initiative', 'Leadership'],
      ['Empathy', 'Diplomacy', 'Patience', 'Cooperation'],
      ['Creativity', 'Expression', 'Optimism', 'Humour'],
      ['Order', 'Endurance', 'Loyalty', 'Practicality'],
      ['Adaptability', 'Curiosity', 'Daring', 'Freedom'],
      ['Empathy', 'Responsibility', 'Sense of beauty', 'Protectiveness'],
      ['Intuition', 'Analysis', 'Depth', 'Wisdom'],
      ['Ambition', 'Organisation', 'Resolve', 'Abundance'],
      ['Compassion', 'Generosity', 'Idealism', 'Forgiveness'],
    ],
    'ru': [
      ['Смелость', 'Независимость', 'Инициатива', 'Лидерство'],
      ['Эмпатия', 'Дипломатия', 'Терпение', 'Сотрудничество'],
      ['Творчество', 'Общение', 'Оптимизм', 'Юмор'],
      ['Порядок', 'Выносливость', 'Верность', 'Практичность'],
      ['Гибкость', 'Любопытство', 'Смелость', 'Свобода'],
      ['Эмпатия', 'Ответственность', 'Чувство прекрасного', 'Забота'],
      ['Интуиция', 'Анализ', 'Глубина', 'Мудрость'],
      ['Амбиции', 'Организованность', 'Решимость', 'Изобилие'],
      ['Сострадание', 'Щедрость', 'Идеализм', 'Прощение'],
    ],
    'tr': [
      ['Cesaret', 'Bağımsızlık', 'Girişim', 'Liderlik'],
      ['Empati', 'Diplomasi', 'Sabır', 'İş birliği'],
      ['Yaratıcılık', 'İletişim', 'İyimserlik', 'Mizah'],
      ['Düzen', 'Dayanıklılık', 'Sadakat', 'Pratiklik'],
      ['Uyum', 'Merak', 'Cesaret', 'Özgürlük'],
      ['Empati', 'Sorumluluk', 'Estetik duyarlılık', 'Koruyuculuk'],
      ['Sezgi', 'Analiz', 'Derinlik', 'Bilgelik'],
      ['Hırs', 'Organizasyon', 'Kararlılık', 'Bolluk'],
      ['Merhamet', 'Cömertlik', 'İdealizm', 'Bağışlama'],
    ],
  };

  static const _angels = <String, Map<int, (String, String)>>{
    'az': {
      111: (
        'Yeni başlanğıclar',
        'Fikirlərin sürətlə reallığa çevrilir. Bu gün niyyətini aydın yaz.',
      ),
      222: ('Balans və ahəng', 'Münasibətlərdə səbir və əməkdaşlıq vaxtıdır.'),
      333: ('Böyümə və yaradıcılıq', 'Özünü ifadə et — ilham yanındadır.'),
      444: (
        'Sabitlik və qoruma',
        'Düzgün yoldasan. Qurduğun təməl möhkəmdir, davam et.',
      ),
      555: ('Dəyişim', 'Köhnə nəyisə buraxmaq yeniyə yer açır.'),
      777: ('Ruhani refleksiya', 'Daxili səsini dinlə; cavab içindədir.'),
      888: ('Bolluq', 'Səyinin bəhrəsi yaxınlaşır — qəbul etməyə açıq ol.'),
      999: ('Tamamlanma', 'Bir fəsil bağlanır, yenisi üçün hazırlaş.'),
    },
    'en': {
      111: (
        'New beginnings',
        'Your thoughts are quickly becoming reality. Write your intention '
            'clearly today.',
      ),
      222: (
        'Balance and harmony',
        'A time for patience and cooperation in relationships.',
      ),
      333: (
        'Growth and creativity',
        'Express yourself — inspiration is close by.',
      ),
      444: (
        'Stability and protection',
        "You're on the right path. The foundation you've built is solid — "
            'keep going.',
      ),
      555: ('Change', 'Letting go of something old makes room for the new.'),
      777: (
        'Spiritual reflection',
        'Listen to your inner voice; the answer is within.',
      ),
      888: (
        'Abundance',
        'The fruit of your effort is near — be open to receiving it.',
      ),
      999: ('Completion', 'One chapter closes; get ready for the next.'),
    },
    'ru': {
      111: (
        'Новые начала',
        'Мысли быстро становятся реальностью. Сегодня чётко запиши своё '
            'намерение.',
      ),
      222: (
        'Баланс и гармония',
        'Время терпения и сотрудничества в отношениях.',
      ),
      333: ('Рост и творчество', 'Выражай себя — вдохновение рядом.'),
      444: (
        'Стабильность и защита',
        'Ты на верном пути. Фундамент прочный — продолжай.',
      ),
      555: ('Перемены', 'Отпуская старое, ты освобождаешь место новому.'),
      777: (
        'Духовное размышление',
        'Прислушайся к внутреннему голосу: ответ внутри.',
      ),
      888: ('Изобилие', 'Плоды твоих усилий близко — будь готов их принять.'),
      999: ('Завершение', 'Одна глава закрывается — готовься к новой.'),
    },
    'tr': {
      111: (
        'Yeni başlangıçlar',
        'Düşüncelerin hızla gerçeğe dönüşüyor. Bugün niyetini açıkça yaz.',
      ),
      222: ('Denge ve uyum', 'İlişkilerde sabır ve iş birliği zamanı.'),
      333: ('Büyüme ve yaratıcılık', 'Kendini ifade et — ilham yanında.'),
      444: (
        'İstikrar ve koruma',
        'Doğru yoldasın. Kurduğun temel sağlam, devam et.',
      ),
      555: ('Değişim', 'Eskiyi bırakmak yeniye yer açar.'),
      777: ('Ruhsal yansıma', 'İç sesini dinle; cevap içinde.'),
      888: ('Bolluk', 'Emeğinin meyvesi yaklaşıyor — almaya açık ol.'),
      999: ('Tamamlanma', 'Bir bölüm kapanıyor, yenisine hazırlan.'),
    },
  };
}
