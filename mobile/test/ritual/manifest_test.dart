import 'dart:io';

import 'package:hesperis/cubits/ritual/manifest/manifest_cubit.dart';
import 'package:hesperis/data/contracts/journal/journal_contract.dart';
import 'package:hesperis/data/contracts/progress/progress_contract.dart';
import 'package:hesperis/data/data_sources/local/ritual/manifest_local_data_source.dart';
import 'package:hesperis/data/models/local/daily_progress_model.dart';
import 'package:hesperis/data/models/local/journal_entry_model.dart';
import 'package:hesperis/data/models/local/ritual/manifest_state_model.dart';
import 'package:hesperis/data/repositories/ritual/manifest_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';

class _FakeProgress implements ProgressContract {
  final days = <String, DailyProgressModel>{};

  @override
  DailyProgressModel forDay(DateTime day) {
    final key = DailyProgressModel.keyFor(day);
    return days[key] ?? DailyProgressModel(date: key);
  }

  @override
  Future<DailyProgressModel> update(
    DateTime day,
    DailyProgressModel Function(DailyProgressModel current) change,
  ) async {
    final next = change(forDay(day));
    days[next.date] = next;
    return next;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeJournal implements JournalContract {
  final saved = <String, JournalEntryModel>{};

  @override
  Future<JournalEntryModel> save(JournalEntryModel entry) async =>
      saved[entry.id] = entry;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  final day1 = DateTime(2026, 11, 21, 9);
  final day2 = DateTime(2026, 11, 22, 9);

  group('ManifestStateModel', () {
    test('369 counts morning 3 → day 6 → evening 9', () {
      var s = ManifestStateModel.start(ManifestMethod.m369, ' I am ', day1);
      expect(s.intention, 'I am');
      expect(s.currentSession(day1), 0);

      final completed = <int>[];
      for (var i = 0; i < 18; i++) {
        final r = s.record(day1, 'I am');
        s = r.state;
        if (r.completedSession != null) completed.add(r.completedSession!);
      }
      expect(completed, [0, 1, 2]);
      expect(s.countsFor(day1), [3, 6, 9]);
      expect(s.dayComplete(day1), isTrue);
      expect(s.writtenOn(day1), 18);

      // Further writes are ignored once the day is done.
      expect(identical(s.record(day1, 'x').state, s), isTrue);

      // Next day starts fresh and is day 2.
      expect(s.dayNumber(day2), 2);
      expect(s.countsFor(day2), [0, 0, 0]);
      expect(s.currentSession(day2), 0);
    });

    test('empty text does not count', () {
      final s = ManifestStateModel.start(ManifestMethod.m369, 'x', day1);
      expect(s.record(day1, '   ').state.writtenOn(day1), 0);
    });

    test('recent lines keep the last 5 of the day', () {
      var s = ManifestStateModel.start(ManifestMethod.m369, 'x', day1);
      for (var i = 1; i <= 7; i++) {
        s = s.record(day1, 'line $i').state;
      }
      expect(s.linesFor(day1), [
        'line 3',
        'line 4',
        'line 5',
        'line 6',
        'line 7',
      ]);
      expect(s.linesFor(day2), isEmpty);
    });

    test('555 needs 55 per day for 5 days', () {
      var s = ManifestStateModel.start(ManifestMethod.m555, 'x', day1);
      int? done;
      for (var i = 0; i < 55; i++) {
        final r = s.record(day1, 'x');
        s = r.state;
        done = r.completedSession ?? done;
      }
      expect(done, 0);
      expect(s.dayComplete(day1), isTrue);
      expect(s.runComplete(day1), isFalse);

      final day5 = DateTime(2026, 11, 25, 8);
      expect(s.dayNumber(day5), 5);
      for (var i = 0; i < 55; i++) {
        s = s.record(day5, 'x').state;
      }
      expect(s.runComplete(day5), isTrue);
      expect(s.runComplete(DateTime(2026, 11, 26)), isTrue);
    });

    test('json round trip', () {
      var s = ManifestStateModel.start(ManifestMethod.m555, 'x', day1);
      s = s.record(day1, 'a').state;
      expect(ManifestStateModel.fromJson(s.toJson()), s);
    });
  });

  group('persistence', () {
    late Directory dir;

    setUp(() async {
      dir = await Directory.systemTemp.createTemp('ritual_manifest');
      Hive.init(dir.path);
    });

    tearDown(() async {
      await Hive.close();
      await dir.delete(recursive: true);
    });

    test('repository saves per method and per day', () async {
      final repo = ManifestRepository(
        ManifestLocalDataSource(boxName: 'manifest_test'),
      );
      expect(await repo.load(ManifestMethod.m369), isNull);
      await repo.start(ManifestMethod.m369, 'I am', day1);
      await repo.write(ManifestMethod.m369, day1, 'I am');
      await repo.write(ManifestMethod.m369, day1, 'I am');

      final fresh = ManifestRepository(
        ManifestLocalDataSource(boxName: 'manifest_test'),
      );
      final s = await fresh.load(ManifestMethod.m369);
      expect(s!.countsFor(day1), [2, 0, 0]);
      expect(await fresh.load(ManifestMethod.m555), isNull);

      await fresh.reset(ManifestMethod.m369);
      expect(await fresh.load(ManifestMethod.m369), isNull);
    });

    test('cubit marks intentionDone and journals the intention', () async {
      final progress = _FakeProgress();
      final journal = _FakeJournal();
      final cubit = ManifestCubit(
        ManifestMethod.m369,
        ManifestRepository(ManifestLocalDataSource(boxName: 'manifest_cubit')),
        progress,
        journal,
        clock: () => day1,
      );
      await cubit.load();
      expect(cubit.data!.state, isNull);

      await cubit.start('I am', journalTitle: 'New Moon');
      await cubit.start('I am, really', journalTitle: 'New Moon');
      expect(journal.saved.length, 1, reason: 'same run day → same entry');
      expect(journal.saved.values.single.type, JournalType.intention);
      expect(journal.saved.values.single.body, 'I am, really');

      expect(await cubit.write('I am'), isFalse);
      expect(await cubit.write('I am'), isFalse);
      expect(progress.forDay(day1).intentionDone, isFalse);
      expect(await cubit.write('I am'), isTrue);
      expect(progress.forDay(day1).intentionDone, isTrue);
      expect(cubit.data!.justCompleted, 0);

      cubit.continueToNextSession();
      expect(cubit.data!.justCompleted, isNull);
      expect(cubit.data!.currentSession, 1);
      await cubit.close();
    });
  });
}
