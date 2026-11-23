import 'dart:convert';
import 'dart:io';

import 'package:hesperis/core/astro/moon_calculator.dart';
import 'package:hesperis/cubits/today/achievements/achievements_cubit.dart';
import 'package:hesperis/cubits/today/evening/evening_cubit.dart';
import 'package:hesperis/cubits/today/mood/mood_cubit.dart';
import 'package:hesperis/cubits/today/today/today_cubit.dart';
import 'package:hesperis/cubits/today/today/today_message.dart';
import 'package:flutter_test/flutter_test.dart';

/// Keys the Today screens build dynamically must exist in every language.
void main() {
  final dynamicKeys = [
    for (var i = 1; i <= 7; i++) ...[
      'today_weekday_$i',
      'today_weekday_short_$i',
      'today_affirmation_$i',
      'today_question_$i',
    ],
    for (var i = 1; i <= 12; i++) 'today_month_$i',
    for (var i = 1; i <= 9; i++) 'today_msg_day_$i',
    for (var i = 0; i < moodCount; i++) 'today_mood_$i',
    for (final id in moodTagIds) 'today_tag_$id',
    for (final k in IntentionKept.values) 'today_kept_${k.name}',
    for (final p in MoonPhase.values) ...[
      TodayMessage.phaseNameKey(p),
      TodayMessage.phaseSentenceKey(p),
    ],
    for (final b in AchievementsCubit.badgesFor(const AchievementStats()))
      'today_badge_${b.id}',
  ];

  test('rotation sizes match the localized lists', () {
    expect(TodayCubit.affirmationCount, 7);
    expect(EveningCubit.questionCount, 7);
  });

  for (final lang in ['az', 'en', 'ru', 'tr']) {
    test('$lang has every dynamic Today key', () {
      final map = jsonDecode(
        File('assets/lang/$lang.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      final missing = dynamicKeys.where((k) => !map.containsKey(k)).toList();
      expect(missing, isEmpty);
    });
  }
}
