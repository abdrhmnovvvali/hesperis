import 'dart:io';

import 'package:hesperis/core/base/hive/keyed_hive.dart';
import 'package:hesperis/data/contracts/profile/profile_contract.dart';
import 'package:hesperis/data/contracts/tarot/tarot_contract.dart';
import 'package:hesperis/data/data_sources/local/journal/journal_local_data_source.dart';
import 'package:hesperis/data/data_sources/local/progress/progress_local_data_source.dart';
import 'package:hesperis/data/models/content/tarot_card_model.dart';
import 'package:hesperis/data/models/local/daily_progress_model.dart';
import 'package:hesperis/data/models/local/journal_entry_model.dart';
import 'package:hesperis/data/models/local/user_profile_local_model.dart';
import 'package:hesperis/data/repositories/journal/journal_repository.dart';
import 'package:hesperis/data/repositories/progress/progress_repository.dart';
import 'package:hive_ce/hive.dart';

class MemoryProfile implements ProfileContract {
  MemoryProfile([this.current]);

  @override
  UserProfileLocalModel? current;

  @override
  Future<void> save(UserProfileLocalModel profile) async => current = profile;

  @override
  Future<void> syncPending() async {}
}

TarotCardModel fakeCard(String id, String name, {int number = 17}) =>
    TarotCardModel(
      id: id,
      arcana: TarotArcana.major,
      number: number,
      name: name,
      keywords: const [],
      upright: '',
      reversed: '',
      question: '',
      yesNo: YesNo.yes,
    );

class FakeTarot implements TarotContract {
  FakeTarot({this.reversed = false});

  final bool reversed;
  final star = fakeCard('major_17', 'Ulduz');
  final fool = fakeCard('major_00', 'Dəli', number: 0);
  String? lastSeed;

  @override
  Future<List<TarotCardModel>> deck(String languageCode) async => [star, fool];

  @override
  Future<TarotCardModel?> byId(String id, String languageCode) async =>
      (await deck(languageCode)).where((c) => c.id == id).firstOrNull;

  @override
  Future<DrawnCard> dailyCard(
    DateTime day,
    String userSeed,
    String languageCode,
  ) async {
    lastSeed = userSeed;
    return DrawnCard(star, reversed: reversed);
  }

  @override
  Future<List<DrawnCard>> draw(
    int count,
    String languageCode, {
    bool allowReversed = true,
  }) async => [DrawnCard(star)];
}

/// Real repositories on temporary Hive boxes.
class TodayStores {
  late Directory _dir;
  late ProgressRepository progress;
  late JournalRepository journal;

  Future<void> open() async {
    _dir = await Directory.systemTemp.createTemp('today_test');
    Hive.init(_dir.path);
    progress = ProgressRepository(
      ProgressLocalDataSource(
        KeyedHive(
          await Hive.openBox<String>('progress'),
          DailyProgressModel.fromJson,
        ),
      ),
    );
    journal = JournalRepository(
      JournalLocalDataSource(
        KeyedHive(
          await Hive.openBox<String>('journal'),
          JournalEntryModel.fromJson,
        ),
      ),
    );
  }

  Future<void> close() async {
    await Hive.close();
    await _dir.delete(recursive: true);
  }

  /// Marks [day] as a streak day (2 steps).
  Future<void> activeDay(DateTime day) =>
      progress.update(day, (p) => p.copyWith(mood: 2, cardId: 'major_17'));
}
