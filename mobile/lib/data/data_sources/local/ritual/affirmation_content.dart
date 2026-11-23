enum AffirmationCategory {
  morning,
  love,
  abundance,
  selfLove,
  confidence,
  success,
}

class Affirmation {
  const Affirmation(this.id, this.category, this.text);

  /// Stable across languages: `<category>_<index>`.
  final String id;
  final AffirmationCategory category;
  final String text;
}

/// Bundled affirmation library (az + en; ru/tr fall back to en until
/// translated content arrives from the backend).
class AffirmationContent {
  const AffirmationContent._();

  static List<Affirmation> forCategory(
    AffirmationCategory category,
    String languageCode,
  ) {
    final lang = _data.containsKey(languageCode) ? languageCode : 'en';
    final texts = _data[lang]![category]!;
    return [
      for (var i = 0; i < texts.length; i++)
        Affirmation('${category.name}_$i', category, texts[i]),
    ];
  }

  static const _data = <String, Map<AffirmationCategory, List<String>>>{
    'az': {
      AffirmationCategory.morning: [
        'Bu gün mənə yeni imkanlar gətirir.',
        'Mən günümü sakitliklə qarşılayıram.',
        'Enerjim aydın və güclüdür.',
        'Hər nəfəsim mənə yeni güc verir.',
        'Bu günü sevgi və diqqətlə yaşayıram.',
        'Səhərin işığı içimdəki işığı oyadır.',
      ],
      AffirmationCategory.love: [
        'Mən sevilməyə layiqəm.',
        'Ürəyim açıqdır, sevgi asanlıqla gəlir.',
        'Münasibətlərim hörmət üzərində qurulub.',
        'Verdiyim sevgi mənə qat-qat qayıdır.',
        'Sağlam və xoşbəxt münasibətləri cəlb edirəm.',
        'Sevgini həm verməyə, həm də qəbul etməyə hazıram.',
      ],
      AffirmationCategory.abundance: [
        'Bolluq mənə təbii şəkildə axır.',
        'Mən dəyərimi bilirəm və qəbul edirəm.',
        'Pul mənim üçün azadlıq vasitəsidir.',
        'Kainat mənə ehtiyacım olan hər şeyi verir.',
        'Hər gün yeni bolluq qapıları açılır.',
        'Sahib olduqlarıma görə minnətdaram, daha çoxu yoldadır.',
      ],
      AffirmationCategory.selfLove: [
        'Mən öz işığıma güvənirəm.',
        'Olduğum kimi kifayətəm.',
        'Özümə qarşı mehriban olmağı seçirəm.',
        'Bədənimə və ruhuma qayğı göstərirəm.',
        'Keçmişimi bağışlayır, indimi qucaqlayıram.',
        'Mən sevgiyə və hörmətə layiqəm.',
      ],
      AffirmationCategory.confidence: [
        'Səsim dəyərlidir.',
        'Mən çətinliklərdən güclü çıxıram.',
        'Qərarlarıma inanıram.',
        'Bacarıqlarıma tam güvənirəm.',
        'Qorxuya baxmayaraq irəli addımlayıram.',
        'Mən öz həyatımın müəllifiyəm.',
      ],
      AffirmationCategory.success: [
        'Hər addımım məni məqsədimə yaxınlaşdırır.',
        'Uğur mənim təbii halımdır.',
        'Zəhmətimin bəhrəsini görürəm.',
        'Fürsətləri asanlıqla görür və dəyərləndirirəm.',
        'İşimdə ilham və aydınlıq tapıram.',
        'Arzularım reallığa çevrilir.',
      ],
    },
    'en': {
      AffirmationCategory.morning: [
        'Today brings me new opportunities.',
        'I greet my day with calm.',
        'My energy is clear and strong.',
        'Every breath gives me new strength.',
        'I live this day with love and attention.',
        'The morning light wakes the light within me.',
      ],
      AffirmationCategory.love: [
        'I am worthy of being loved.',
        'My heart is open; love comes easily.',
        'My relationships are built on respect.',
        'The love I give returns to me many times over.',
        'I attract healthy, happy relationships.',
        'I am ready to both give and receive love.',
      ],
      AffirmationCategory.abundance: [
        'Abundance flows to me naturally.',
        'I know my worth and I accept it.',
        'Money is a tool of freedom for me.',
        'The universe gives me everything I need.',
        'New doors of abundance open every day.',
        'I am grateful for what I have; more is on its way.',
      ],
      AffirmationCategory.selfLove: [
        'I trust my own light.',
        'I am enough as I am.',
        'I choose to be kind to myself.',
        'I care for my body and my soul.',
        'I forgive my past and embrace my present.',
        'I deserve love and respect.',
      ],
      AffirmationCategory.confidence: [
        'My voice matters.',
        'I come out of challenges stronger.',
        'I trust my decisions.',
        'I fully trust my abilities.',
        'I step forward even when I feel afraid.',
        'I am the author of my life.',
      ],
      AffirmationCategory.success: [
        'Every step brings me closer to my goal.',
        'Success is my natural state.',
        'I see the fruits of my work.',
        'I notice opportunities and take them with ease.',
        'I find inspiration and clarity in my work.',
        'My dreams are becoming reality.',
      ],
    },
  };
}
