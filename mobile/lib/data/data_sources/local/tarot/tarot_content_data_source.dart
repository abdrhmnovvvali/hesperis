import 'dart:convert';

import 'package:flutter/services.dart';

import '../../../models/content/tarot_card_model.dart';

/// Loads the deck from bundled JSON. Languages without their own file fall
/// back to English (ru/tr content is a follow-up).
class TarotContentDataSource {
  TarotContentDataSource([AssetBundle? bundle])
    : _bundle = bundle ?? rootBundle;

  final AssetBundle _bundle;
  static const _available = {'az', 'en'};

  Future<List<TarotCardModel>> load(String languageCode) async {
    final lang = _available.contains(languageCode) ? languageCode : 'en';
    final raw = await _bundle.loadString('assets/content/tarot/$lang.json');
    final data = json.decode(raw) as Map<String, dynamic>;
    YesNo yn(String v) => YesNo.values.byName(v);

    final cards = <TarotCardModel>[
      for (final m in data['major'] as List)
        TarotCardModel(
          id: m['id'] as String,
          arcana: TarotArcana.major,
          number: m['number'] as int,
          name: m['name'] as String,
          keywords: (m['keywords'] as List).cast<String>(),
          upright: m['upright'] as String,
          reversed: m['reversed'] as String,
          love: m['love'] as String?,
          career: m['career'] as String?,
          question: m['question'] as String,
          yesNo: yn(m['yes_no'] as String),
        ),
    ];

    final suits = data['suits'] as Map<String, dynamic>;
    final ranks = data['ranks'] as List;
    final question = data['minor_question'] as String;
    for (final suit in TarotSuit.values) {
      final s = suits[suit.name] as Map<String, dynamic>;
      final theme = s['theme'] as String;
      for (final r in ranks) {
        final rank = r['rank'] as int;
        cards.add(
          TarotCardModel(
            id: '${suit.name}_${rank.toString().padLeft(2, '0')}',
            arcana: TarotArcana.minor,
            suit: suit,
            number: rank,
            name: lang == 'az'
                ? '${s['name']} ${r['name']}'
                : '${r['name']} ${s['name']}',
            keywords: (r['keywords'] as List).cast<String>(),
            upright: _sentence(
              (r['upright'] as String).replaceAll('{theme}', theme),
            ),
            reversed: _sentence(
              (r['reversed'] as String).replaceAll('{theme}', theme),
            ),
            question: _sentence(question.replaceAll('{theme}', theme)),
            yesNo: yn(r['yes_no'] as String),
          ),
        );
      }
    }
    return cards;
  }

  /// Templates can start with a lower-case theme ("emosiyalar və…").
  static String _sentence(String text) =>
      text.isEmpty ? text : text[0].toUpperCase() + text.substring(1);
}
