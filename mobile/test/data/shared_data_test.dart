import 'dart:io';

import 'package:hesperis/core/base/hive/keyed_hive.dart';
import 'package:hesperis/core/utils/stable_hash.dart';
import 'package:hesperis/data/data_sources/local/progress/progress_local_data_source.dart';
import 'package:hesperis/data/data_sources/local/tarot/tarot_content_data_source.dart';
import 'package:hesperis/data/models/content/tarot_card_model.dart';
import 'package:hesperis/data/models/local/daily_progress_model.dart';
import 'package:hesperis/data/repositories/progress/progress_repository.dart';
import 'package:hesperis/data/repositories/tarot/tarot_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('tarot deck', () {
    final repo = TarotRepository(TarotContentDataSource());

    for (final lang in ['az', 'en', 'ru']) {
      test('$lang has 78 unique cards', () async {
        final deck = await repo.deck(lang);
        expect(deck.length, 78);
        expect(deck.map((c) => c.id).toSet().length, 78);
        expect(deck.where((c) => c.isMajor).length, 22);
      });
    }

    test('daily card is stable for a day and user', () async {
      final a = await repo.dailyCard(DateTime(2026, 11, 21), 'u1', 'az');
      final b = await repo.dailyCard(DateTime(2026, 11, 21), 'u1', 'az');
      expect(a, b);
    });

    test('daily card does not depend on per-run hash seeds', () async {
      // Pinned value: must stay identical across app launches and runs.
      final card = await repo.dailyCard(DateTime(2026, 11, 21), 'Nərmin', 'az');
      expect(stableHash([2026, 11, 21, 'Nərmin']), 1999607687);
      expect(card.card.id, isNotEmpty);
    });

    test('draw returns distinct cards', () async {
      final cards = await repo.draw(3, 'az');
      expect(cards.map((c) => c.card.id).toSet().length, 3);
    });

    test('reversed answers soften', () {
      const card = TarotCardModel(
        id: 'x',
        arcana: TarotArcana.major,
        number: 0,
        name: 'x',
        keywords: [],
        upright: '',
        reversed: '',
        question: '',
        yesNo: YesNo.yes,
      );
      expect(const DrawnCard(card, reversed: true).answer, YesNo.maybe);
    });
  });

  group('progress streak', () {
    late Directory dir;
    late ProgressRepository repo;

    setUp(() async {
      dir = await Directory.systemTemp.createTemp('progress');
      Hive.init(dir.path);
      final box = await Hive.openBox<String>('p');
      repo = ProgressRepository(
        ProgressLocalDataSource(KeyedHive(box, DailyProgressModel.fromJson)),
      );
    });

    tearDown(() async {
      await Hive.close();
      await dir.delete(recursive: true);
    });

    Future<void> doDay(DateTime d) =>
        repo.update(d, (p) => p.copyWith(mood: 2, cardId: 'major_00'));

    test('counts consecutive days, today optional', () async {
      final today = DateTime(2026, 11, 21);
      await doDay(today.subtract(const Duration(days: 1)));
      await doDay(today.subtract(const Duration(days: 2)));
      await doDay(today.subtract(const Duration(days: 4)));
      expect(repo.currentStreak(today), 2);
      await doDay(today);
      expect(repo.currentStreak(today), 3);
      expect(repo.longestStreak(), 3);
    });
  });
}
