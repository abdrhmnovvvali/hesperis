import 'dart:io';

import 'package:hesperis/core/base/cubit/base_cubit.dart';
import 'package:hesperis/cubits/me/journal_editor/journal_editor_cubit.dart';
import 'package:hesperis/cubits/me/love_test/love_test_cubit.dart';
import 'package:hesperis/cubits/me/overview/me_overview_cubit.dart';
import 'package:hesperis/cubits/me/settings/me_settings_cubit.dart';
import 'package:hesperis/cubits/me/shadow_work/shadow_progress.dart';
import 'package:hesperis/cubits/me/shadow_work/shadow_work_cubit.dart';
import 'package:hesperis/core/astro/moon_calculator.dart';
import 'package:hesperis/data/data_sources/local/me/me_content.dart';
import 'package:hesperis/data/data_sources/local/me/me_local_data_source.dart';
import 'package:hesperis/data/models/local/journal_entry_model.dart';
import 'package:hesperis/data/models/local/me/love_test_result_model.dart';
import 'package:hesperis/data/models/local/me/me_prefs_model.dart';
import 'package:hesperis/data/models/local/user_profile_local_model.dart';
import 'package:hesperis/data/repositories/me/me_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fakes/fake_astro.dart';
import '../fakes/fake_notifications.dart';

import 'package:hive_ce/hive.dart';

import 'fakes.dart';

void main() {
  final now = DateTime(2026, 11, 21, 21, 48);
  DateTime clock() => now;

  group('JournalEditorArgs', () {
    test('parses query params', () {
      final args = JournalEditorArgs.fromQuery(const {
        'type': 'dream',
        'card': 'major_17',
        'prompt': 'What did you see?',
      });
      expect(args.type, JournalType.dream);
      expect(args.cardId, 'major_17');
      expect(args.prompt, 'What did you see?');
      expect(args.entryId, isNull);
    });

    test('ignores unknown type and blank values', () {
      final args = JournalEditorArgs.fromQuery(const {
        'type': 'nope',
        'card': '',
        'prompt': '  ',
      });
      expect(args.type, isNull);
      expect(args.cardId, isNull);
      expect(args.prompt, isNull);
    });
  });

  group('JournalEditorCubit', () {
    late FakeJournal journal;
    late FakeProgress progress;

    setUp(() {
      journal = FakeJournal();
      progress = FakeProgress();
    });

    JournalEditorCubit editor(JournalEditorArgs args) => JournalEditorCubit(
      journal,
      FakeTarot(),
      progress,
      args: args,
      clock: clock,
    );

    test('creates an entry from query params', () async {
      final cubit = editor(
        JournalEditorArgs.fromQuery(const {
          'type': 'tarot',
          'card': 'major_17',
          'prompt': 'Q?',
        }),
      );
      expect(cubit.state.isNew, isTrue);
      expect(cubit.state.type, JournalType.tarot);
      expect(cubit.state.canSave, isFalse);

      await cubit.loadCardName('az');
      expect(cubit.state.cardName, 'Star-az');

      cubit
        ..setBody('  Hope  ')
        ..setMood(3);
      expect(cubit.state.dirty, isTrue);
      expect(await cubit.save(), isTrue);

      final saved = journal.entries().single;
      expect(saved.type, JournalType.tarot);
      expect(saved.body, 'Hope');
      expect(saved.title, isNull);
      expect(saved.prompt, 'Q?');
      expect(saved.cardId, 'major_17');
      expect(saved.mood, 3);
      expect(saved.createdAt, now);
      expect(saved.moonPhase, MoonCalculator.phase(now.toUtc()).name);
      expect(cubit.state.status, JournalEditorStatus.saved);
      expect(cubit.state.dirty, isFalse);
      await cubit.close();
    });

    test('new entry picks up today\'s card as context', () async {
      await progress.update(now, (p) => p.copyWith(cardId: 'major_03'));
      final cubit = editor(const JournalEditorArgs());
      expect(cubit.state.type, JournalType.daily);
      expect(cubit.state.cardId, 'major_03');
      await cubit.close();
    });

    test('edits and deletes an existing entry', () async {
      final created = DateTime(2026, 11, 18, 9);
      await journal.save(
        JournalEntryModel(
          id: 'j_1',
          type: JournalType.shadow,
          body: 'old',
          createdAt: created,
          prompt: 'P',
          moonPhase: MoonPhase.fullMoon.name,
        ),
      );
      final cubit = editor(
        JournalEditorArgs.fromQuery(const {}, entryId: 'j_1'),
      );
      expect(cubit.state.isNew, isFalse);
      expect(cubit.state.body, 'old');
      expect(cubit.state.moonPhase, MoonPhase.fullMoon);
      expect(cubit.state.dirty, isFalse);

      cubit
        ..setTitle('Title')
        ..setBody('new')
        ..setType(JournalType.daily);
      await cubit.save();
      final e = journal.byId('j_1')!;
      expect(journal.count, 1);
      expect(e.body, 'new');
      expect(e.title, 'Title');
      expect(e.type, JournalType.daily);
      expect(e.createdAt, created);
      expect(e.prompt, 'P');

      await cubit.delete();
      expect(journal.count, 0);
      expect(cubit.state.status, JournalEditorStatus.deleted);
      await cubit.close();
    });

    test('unknown id is reported as not found', () async {
      final cubit = editor(const JournalEditorArgs(entryId: 'missing'));
      expect(cubit.state.status, JournalEditorStatus.notFound);
      expect(await cubit.save(), isFalse);
      await cubit.close();
    });
  });

  group('Me overview', () {
    test('loads entries, filters and shadow progress', () async {
      final journal = FakeJournal();
      await journal.save(
        JournalEntryModel(
          id: 'a',
          type: JournalType.dream,
          body: 'sea',
          createdAt: now.subtract(const Duration(days: 1)),
        ),
      );
      await journal.save(
        JournalEntryModel(
          id: ShadowProgress.entryId(0, 0, now),
          type: JournalType.shadow,
          body: 'x',
          createdAt: now,
        ),
      );
      final profile = FakeProfile(
        UserProfileLocalModel(
          name: 'Nərmin',
          birthDate: DateTime(1997, 11, 14),
        ),
      );
      final cubit = MeOverviewCubit(
        journal,
        FakeProgress(),
        profile,
        FakeMe(),
        FakeAstro(),
        clock: clock,
      );
      await cubit.load();
      final data = (cubit.state as Success<MeOverview>).data;
      expect(data.entries.first.type, JournalType.shadow);
      expect(data.week, hasLength(7));
      expect(data.moonSign, isNotNull);
      expect(data.insight.kind, MoodInsightKind.empty);
      expect(data.filtered(null), hasLength(2));
      expect(data.filtered(JournalType.dream).single.id, 'a');
      expect(data.filtered(JournalType.gratitude), isEmpty);
      expect(data.shadow.answered[0], {0});

      final filter = JournalFilterCubit();
      expect(filter.state, isNull);
      filter.select(JournalType.dream);
      expect(filter.state, JournalType.dream);
      await filter.close();
      await cubit.close();
    });

    MoodDay day(int d, int? score) => MoodDay(
      date: DateTime(2026, 11, d),
      phase: MoonPhase.waxingGibbous,
      score: score,
    );

    test('mood insight', () {
      expect(
        MoodInsight.compute([day(1, 4)], waxingToday: true).kind,
        MoodInsightKind.empty,
      );
      final rising = MoodInsight.compute([
        day(1, 5),
        day(2, 4),
        day(3, 6),
        day(4, null),
        day(5, 7),
        day(6, 8),
      ], waxingToday: true);
      expect(rising.kind, MoodInsightKind.risingWaxing);
      expect(rising.days, 3);
      expect(
        MoodInsight.compute([
          day(1, 4),
          day(2, 6),
          day(3, 8),
        ], waxingToday: false).kind,
        MoodInsightKind.risingWaning,
      );
      final falling = MoodInsight.compute([
        day(1, 8),
        day(2, 6),
        day(3, 4),
      ], waxingToday: true);
      expect(falling.kind, MoodInsightKind.falling);
      final steady = MoodInsight.compute([
        day(1, 6),
        day(2, 6),
        day(3, 7),
      ], waxingToday: true);
      expect(steady.kind, MoodInsightKind.steady);
      expect(steady.average, 6);
    });
  });

  group('Shadow work', () {
    test('entry ids round-trip and drive topic status', () {
      final id = ShadowProgress.entryId(2, 1, now);
      expect(ShadowProgress.parseEntryId(id), (2, 1));
      expect(ShadowProgress.parseEntryId('j_123'), isNull);
      expect(ShadowProgress.parseEntryId('shadow_nope_1_2'), isNull);

      const p = ShadowProgress({
        0: {0, 1, 2},
        1: {0},
      });
      expect(p.status(0), ShadowTopicStatus.done);
      expect(p.status(1), ShadowTopicStatus.current);
      expect(p.status(2), ShadowTopicStatus.locked);
      expect(p.currentTopic, 1);
      expect(p.nextPrompt(1), 1);
      expect(p.doneCount, 1);
    });

    test('save, deeper, locked topics and drafts', () async {
      final journal = FakeJournal();
      final me = FakeMe();
      final cubit = ShadowWorkCubit(journal, me, clock: clock);
      await cubit.load();
      expect(cubit.state.topic, 0);
      expect(cubit.selectTopic(3), isFalse);

      cubit.deeper();
      expect(cubit.state.prompt, 1);
      cubit
        ..deeper()
        ..deeper();
      expect(cubit.state.prompt, 0);

      cubit.setAnswer('My answer');
      await cubit.saveDraft();
      expect(me.draft?.text, 'My answer');

      expect(await cubit.save('Prompt text'), isTrue);
      final e = journal.entries().single;
      expect(e.type, JournalType.shadow);
      expect(e.prompt, 'Prompt text');
      expect(ShadowProgress.parseEntryId(e.id), (0, 0));
      expect(me.draft, isNull);
      expect(cubit.state.prompt, 1);
      expect(cubit.state.answer, '');
      await cubit.close();

      // A fresh screen resumes at the next unanswered prompt.
      await me.saveShadowDraft(null);
      final again = ShadowWorkCubit(journal, me, clock: clock);
      await again.load();
      expect(again.state.prompt, 1);
      await again.close();
    });
  });

  group('Love language test', () {
    test('scores answers per language', () {
      final scores = LoveTestCubit.score([0, 1, null]);
      expect(scores[LoveLanguage.words], 1);
      expect(scores[LoveLanguage.time], 1);
      expect(scores.values.fold<int>(0, (a, b) => a + b), 2);
    });

    test('percentages add up to 100 and pick the dominant', () {
      final r = LoveTestResultModel(
        scores: const {
          LoveLanguage.words: 1,
          LoveLanguage.time: 1,
          LoveLanguage.gifts: 1,
          LoveLanguage.service: 0,
          LoveLanguage.touch: 0,
        },
        takenAt: now,
      );
      expect(r.percentages.values.fold<int>(0, (a, b) => a + b), 100);
      expect(r.dominant, LoveLanguage.words);
      final json = LoveTestResultModel.fromJson(r.toJson());
      expect(json, r);
    });

    test('full flow saves a result and allows retake', () async {
      final me = FakeMe();
      final cubit = LoveTestCubit(me, clock: clock);
      await cubit.load();
      expect(cubit.state.result, isNull);
      await cubit.next();
      expect(cubit.state.index, 0, reason: 'next is disabled until answered');

      for (var i = 0; i < loveQuestions.length; i++) {
        // Always pick the "touch" option when offered, else the first.
        final opts = loveQuestions[i].options;
        final touch = opts.indexWhere((o) => o.language == 'touch');
        cubit.pick(touch < 0 ? 0 : touch);
        await cubit.next();
      }
      expect(cubit.state.result, isNotNull);
      expect(cubit.state.result!.dominant, LoveLanguage.touch);
      expect(me.result, cubit.state.result);

      cubit.retake();
      expect(cubit.state.result, isNull);
      expect(cubit.state.index, 0);
      expect(cubit.state.answers.every((a) => a == null), isTrue);

      cubit
        ..pick(2)
        ..back();
      await cubit.next();
      expect(cubit.state.index, 1);
      cubit.back();
      expect(cubit.state.index, 0);
      await cubit.close();
    });

    test('every question has 4 options with valid languages', () {
      expect(loveQuestions, hasLength(12));
      for (final q in loveQuestions) {
        expect(q.options, hasLength(4));
        for (final o in q.options) {
          expect(LoveLanguage.values.asNameMap()[o.language], isNotNull);
        }
      }
      expect(shadowTopics, hasLength(8));
      for (final t in shadowTopics) {
        expect(t.prompts, hasLength(3));
      }
    });
  });

  group('Settings', () {
    test('persists prefs and profile changes', () async {
      final me = FakeMe();
      final profile = FakeProfile(
        UserProfileLocalModel(name: 'A', birthDate: DateTime(1990)),
      );
      final cubit = MeSettingsCubit(me, profile, FakeNotifications());
      await cubit.load();
      expect(cubit.state.ready, isTrue);
      expect(cubit.state.prefs.morningLabel, '08:30');

      await cubit.setMoonEvents(false);
      await cubit.setJournalLock(true);
      await cubit.setMorning(7, 5);
      await cubit.setEvening(22, 0);
      expect(me.savedPrefs.moonEvents, isFalse);
      expect(me.savedPrefs.journalLock, isTrue);
      expect(me.savedPrefs.morningLabel, '07:05');
      expect(me.savedPrefs.eveningLabel, '22:00');

      await cubit.setInterests({Interest.love});
      expect(profile.current!.interests, {Interest.love});
      expect(profile.current!.name, 'A');

      expect(await cubit.deleteAccount(), isTrue);
      expect(me.deleted, isTrue);
      await cubit.close();
    });

    test('delete failure is reported', () async {
      final me = FakeMe()..failDelete = true;
      final cubit = MeSettingsCubit(me, FakeProfile(), FakeNotifications());
      expect(await cubit.deleteAccount(), isFalse);
      expect(cubit.state.deleting, isFalse);
      await cubit.close();
    });
  });

  group('Me local data', () {
    late Directory dir;

    setUp(() async {
      dir = await Directory.systemTemp.createTemp('me');
      Hive.init(dir.path);
    });

    tearDown(() async {
      await Hive.close();
      await dir.delete(recursive: true);
    });

    test('prefs and results round-trip; wipe runs every step', () async {
      final source = MeLocalDataSource();
      expect(await source.prefs(), const MePrefsModel());
      await source.savePrefs(const MePrefsModel(journalLock: true));
      expect((await source.prefs()).journalLock, isTrue);

      final calls = <String>[];
      final repo = MeRepository(source, [
        () async => calls.add('a'),
        () async => throw StateError('boom'),
        () async => calls.add('c'),
      ]);
      await expectLater(repo.deleteAccount(), throwsStateError);
      expect(calls, ['a', 'c']);
      expect(await source.prefs(), const MePrefsModel());
    });

    test('sign out keeps the server account and wipes even offline', () async {
      final source = MeLocalDataSource();
      await source.savePrefs(const MePrefsModel(journalLock: true));
      final calls = <String>[];
      final repo = MeRepository(
        source,
        [() async => calls.add('wipe')],
        () async => calls.add('delete'),
        () async => throw StateError('offline'),
      );
      await repo.signOut();
      expect(calls, ['wipe']);
      expect(await source.prefs(), const MePrefsModel());
    });
  });
}
