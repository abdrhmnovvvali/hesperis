import 'dart:io';

import 'package:hesperis/data/contracts/journal/journal_contract.dart';
import 'package:hesperis/data/contracts/profile/profile_contract.dart';
import 'package:hesperis/data/contracts/progress/progress_contract.dart';
import 'package:hesperis/data/data_sources/local/tarot/tarot_content_data_source.dart';
import 'package:hesperis/data/data_sources/local/tarot_feature/tarot_feature_local_data_source.dart';
import 'package:hesperis/data/models/local/daily_progress_model.dart';
import 'package:hesperis/data/models/local/journal_entry_model.dart';
import 'package:hesperis/data/models/local/user_profile_local_model.dart';
import 'package:hesperis/data/repositories/tarot/tarot_repository.dart';
import 'package:hesperis/data/repositories/tarot_feature/tarot_feature_repository.dart';
import 'package:hive_ce/hive.dart';

final tarotRepo = TarotRepository(TarotContentDataSource());

DateTime fixedDay() => DateTime(2026, 11, 21, 9);
String en() => 'en';

class FakeProgress implements ProgressContract {
  final Map<String, DailyProgressModel> days = {};
  int updates = 0;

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
    updates++;
    final next = change(forDay(day));
    days[next.date] = next;
    return next;
  }

  @override
  int currentStreak(DateTime today) => 0;

  @override
  int longestStreak() => 0;

  @override
  List<DailyProgressModel> history(DateTime today, int days) => [];

  @override
  int get totalActiveDays => 0;
}

class FakeJournal implements JournalContract {
  final List<JournalEntryModel> saved = [];

  @override
  List<JournalEntryModel> entries({JournalType? type}) => saved;

  @override
  JournalEntryModel? byId(String id) => null;

  @override
  Future<JournalEntryModel> save(JournalEntryModel entry) async {
    saved.add(entry);
    return entry;
  }

  @override
  Future<void> delete(String id) async {}

  @override
  int get count => saved.length;
}

class FakeProfile implements ProfileContract {
  @override
  UserProfileLocalModel? get current => null;

  @override
  Future<void> save(UserProfileLocalModel profile) async {}

  @override
  Future<void> syncPending() async {}
}

/// Hive-backed favorites/readings in a temp dir.
class TempFeature {
  late Directory dir;
  late TarotFeatureRepository repo;

  Future<void> setUp() async {
    dir = await Directory.systemTemp.createTemp('tarot_test');
    Hive.init(dir.path);
    repo = TarotFeatureRepository(
      TarotFeatureLocalDataSource(() => Hive.openBox<String>('fav_test')),
    );
  }

  Future<void> tearDown() async {
    await Hive.close();
    await dir.delete(recursive: true);
  }
}
