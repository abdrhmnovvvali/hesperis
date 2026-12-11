import 'package:hesperis/core/helpers/premium_access.dart';
import 'package:hesperis/cubits/tarot/library/tarot_library_cubit.dart';
import 'package:hesperis/cubits/tarot/reveal/card_reveal_cubit.dart';
import 'package:hesperis/cubits/tarot/spread/spread_draw_cubit.dart';
import 'package:hesperis/cubits/tarot/spread/spread_models.dart';
import 'package:hesperis/cubits/tarot/spread/spread_result_cubit.dart';
import 'package:hesperis/cubits/tarot/spread/spread_synthesis.dart';
import 'package:hesperis/cubits/tarot/tarot_access.dart';
import 'package:hesperis/cubits/tarot/yes_no/yes_no_cubit.dart';
import 'package:hesperis/data/models/content/tarot_card_model.dart';
import 'package:hesperis/data/models/local/journal_entry_model.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final feature = TempFeature();

  setUp(feature.setUp);
  tearDown(feature.tearDown);

  // The gates below are tested as they work once Premium can be bought.
  setUp(() => PremiumAccess.purchasable = true);
  tearDown(() => PremiumAccess.purchasable = false);

  group('Premium not for sale yet', () {
    setUp(() => PremiumAccess.purchasable = false);

    test('every card is open', () async {
      final deck = await tarotRepo.deck('az');
      expect(deck.where(TarotAccess.isLocked), isEmpty);
    });

    test('PRO spreads draw and readings are unlimited', () async {
      for (var i = 0; i < 3; i++) {
        final cubit =
            SpreadDrawCubit(
                tarotRepo,
                feature.repo,
                type: SpreadType.love,
                language: en,
                clock: fixedDay,
              )
              ..toggle(0)
              ..toggle(1)
              ..toggle(2);
        expect(await cubit.draw(), isA<SpreadDrawn>());
        await cubit.close();
      }
    });
  });

  group('CardRevealCubit (daily)', () {
    test('first reveal writes progress once', () async {
      final progress = FakeProgress();
      final cubit = CardRevealCubit(
        tarotRepo,
        progress,
        FakeProfile(),
        feature.repo,
        language: en,
        clock: fixedDay,
      );
      await cubit.loadDaily();
      expect(cubit.state.status, CardRevealStatus.ready);
      expect(cubit.state.revealed, isFalse);

      await cubit.flip(); // reveal
      await cubit.flip(); // hide
      await cubit.flip(); // reveal again
      expect(progress.updates, 1);
      final day = progress.forDay(fixedDay());
      expect(day.cardId, cubit.state.drawn!.card.id);
      expect(day.cardReversed, cubit.state.drawn!.reversed);
      await cubit.close();
    });

    test('already drawn today opens revealed, no new write', () async {
      final progress = FakeProgress();
      await progress.update(
        fixedDay(),
        (p) => p.copyWith(cardId: 'major_17', cardReversed: true),
      );
      final cubit = CardRevealCubit(
        tarotRepo,
        progress,
        FakeProfile(),
        feature.repo,
        language: en,
        clock: fixedDay,
      );
      await cubit.loadDaily();
      expect(cubit.state.revealed, isTrue);
      expect(cubit.state.drawn!.card.id, 'major_17');
      expect(cubit.state.showsReversed, isTrue);
      await cubit.flip();
      await cubit.flip();
      expect(progress.updates, 1);
      cubit.toggleOrientation();
      expect(cubit.state.showsReversed, isFalse);
      expect(cubit.state.meaning, cubit.state.drawn!.card.upright);
      await cubit.close();
    });

    test('library mode never writes progress; favorite toggles', () async {
      final progress = FakeProgress();
      final cubit = CardRevealCubit(
        tarotRepo,
        progress,
        FakeProfile(),
        feature.repo,
        language: en,
        clock: fixedDay,
      );
      await cubit.loadCard('cups_02');
      expect(cubit.state.revealed, isTrue);
      await cubit.flip();
      expect(cubit.state.revealed, isTrue);
      expect(progress.updates, 0);
      await cubit.toggleFavorite();
      expect(cubit.state.favorite, isTrue);
      expect(await feature.repo.favorites(), {'cups_02'});
      await cubit.toggleFavorite();
      expect(await feature.repo.favorites(), isEmpty);
      await cubit.close();
    });
  });

  group('SpreadDrawCubit', () {
    SpreadDrawCubit make() =>
        SpreadDrawCubit(tarotRepo, feature.repo, language: en, clock: fixedDay);

    test('picks at most 3, tap again unpicks', () {
      final cubit = make()
        ..toggle(0)
        ..toggle(4)
        ..toggle(8)
        ..toggle(12);
      expect(cubit.state.picked, [0, 4, 8]);
      expect(cubit.state.ready, isTrue);
      cubit.toggle(4);
      expect(cubit.state.picked, [0, 8]);
      expect(cubit.state.remaining, 1);
      cubit.toggle(99);
      expect(cubit.state.picked, [0, 8]);
    });

    test('draw needs 3 picks and uses the daily free reading', () async {
      final cubit = make()..toggle(1);
      expect(await cubit.draw(), isNull);
      cubit
        ..toggle(2)
        ..toggle(3)
        ..setQuestion('  Should I?  ');
      final first = await cubit.draw();
      expect(first, isA<SpreadDrawn>());
      final reading = (first! as SpreadDrawn).reading;
      expect(reading.cards.length, 3);
      expect(reading.question, 'Should I?');
      expect((await feature.repo.readings(fixedDay())).left, 0);

      final second = await cubit.draw();
      expect(second, isA<SpreadNeedsPremium>());
    });

    test('premium spread routes to paywall', () async {
      final cubit =
          SpreadDrawCubit(
              tarotRepo,
              feature.repo,
              type: SpreadType.love,
              language: en,
            )
            ..toggle(0)
            ..toggle(1)
            ..toggle(2);
      expect(await cubit.draw(), isA<SpreadNeedsPremium>());
    });
  });

  group('SpreadResult', () {
    test(
      'synthesis mentions all three cards; save writes a tarot entry',
      () async {
        final cards = await tarotRepo.draw(3, 'en');
        final reading = SpreadReading(
          type: SpreadType.ppf,
          cards: cards,
          question: 'Q?',
        );
        final text = SpreadSynthesis.build(
          reading,
          (k) => '{first}|{second}|{third}',
        );
        for (final c in cards) {
          expect(text, contains(c.card.name));
        }

        final journal = FakeJournal();
        final cubit = SpreadResultCubit(journal, reading, clock: fixedDay);
        expect(cubit.state.selected, 1);
        cubit.select(2);
        expect(cubit.state.selected, 2);
        expect(await cubit.save(title: 'Q?', body: 'b'), isTrue);
        expect(await cubit.save(title: 'Q?', body: 'b'), isTrue);
        expect(journal.saved, hasLength(1));
        expect(journal.saved.single.type, JournalType.tarot);
        expect(journal.saved.single.prompt, 'Q?');
        expect(journal.saved.single.cardId, cards[1].card.id);
      },
    );
  });

  group('YesNoCubit', () {
    test('answer comes from the drawn card; reset clears', () async {
      final cubit = YesNoCubit(tarotRepo, language: en)..setQuestion('Now?');
      await cubit.draw();
      final drawn = cubit.state.drawn!;
      expect(cubit.state.answer, drawn.answer);
      expect(cubit.state.question, 'Now?');
      cubit.reset();
      expect(cubit.state.shown, isFalse);
    });

    test('reversed softens yes→maybe, maybe→no', () {
      TarotCardModel card(YesNo yn) => TarotCardModel(
        id: 'x',
        arcana: TarotArcana.major,
        number: 0,
        name: 'x',
        keywords: const [],
        upright: '',
        reversed: '',
        question: '',
        yesNo: yn,
      );
      expect(DrawnCard(card(YesNo.yes)).answer, YesNo.yes);
      expect(DrawnCard(card(YesNo.yes), reversed: true).answer, YesNo.maybe);
      expect(DrawnCard(card(YesNo.maybe), reversed: true).answer, YesNo.no);
      expect(DrawnCard(card(YesNo.no), reversed: true).answer, YesNo.no);
    });
  });

  group('Library filtering', () {
    late List<TarotCardModel> deck;
    setUp(() async => deck = await tarotRepo.deck('az'));

    test('sections split the deck', () {
      for (final s in LibrarySection.values) {
        final cards = LibraryFilterState(section: s).apply(deck);
        expect(cards.length, s == LibrarySection.major ? 22 : 14);
      }
    });

    test('search is global and case/İ-insensitive', () {
      final star = deck.firstWhere((c) => c.id == 'major_17');
      final q = star.name.toUpperCase();
      final hits = LibraryFilterState(
        section: LibrarySection.cups,
        query: q,
      ).apply(deck);
      expect(hits, contains(star));
      final kw = LibraryFilterState(query: star.keywords.first).apply(deck);
      expect(kw, contains(star));
      expect(const LibraryFilterState(query: 'zzzqqq').apply(deck), isEmpty);
    });

    test('filter cubit keeps section and query', () {
      final cubit = LibraryFilterCubit()
        ..setSection(LibrarySection.swords)
        ..setQuery('a');
      expect(cubit.state.section, LibrarySection.swords);
      expect(cubit.state.searching, isTrue);
    });

    test('only Ace–3 of each suit are free', () {
      final locked = deck.where(TarotAccess.isLocked).toList();
      expect(locked.length, 4 * 11);
      expect(locked.any((c) => c.isMajor), isFalse);
    });

    test('library cubit loads deck and favorites', () async {
      await feature.repo.toggleFavorite('major_01');
      final cubit = TarotLibraryCubit(tarotRepo, feature.repo, language: en);
      await cubit.load();
      expect(cubit.data!.cards.length, 78);
      expect(cubit.data!.favorites, {'major_01'});
      await cubit.close();
    });
  });
}
