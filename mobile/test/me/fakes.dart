import 'package:hesperis/data/contracts/journal/journal_contract.dart';
import 'package:hesperis/data/contracts/me/me_contract.dart';
import 'package:hesperis/data/contracts/profile/profile_contract.dart';
import 'package:hesperis/data/contracts/progress/progress_contract.dart';
import 'package:hesperis/data/contracts/tarot/tarot_contract.dart';
import 'package:hesperis/data/models/content/tarot_card_model.dart';
import 'package:hesperis/data/models/local/daily_progress_model.dart';
import 'package:hesperis/data/models/local/journal_entry_model.dart';
import 'package:hesperis/data/models/local/me/love_test_result_model.dart';
import 'package:hesperis/data/models/local/me/me_prefs_model.dart';
import 'package:hesperis/data/models/local/me/shadow_draft_model.dart';
import 'package:hesperis/data/models/local/user_profile_local_model.dart';

class FakeJournal implements JournalContract {
  final Map<String, JournalEntryModel> store = {};

  @override
  List<JournalEntryModel> entries({JournalType? type}) =>
      store.values.where((e) => type == null || e.type == type).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  @override
  JournalEntryModel? byId(String id) => store[id];

  @override
  Future<JournalEntryModel> save(JournalEntryModel entry) async =>
      store[entry.id] = entry;

  @override
  Future<void> delete(String id) async => store.remove(id);

  @override
  int get count => store.length;
}

class FakeProgress implements ProgressContract {
  final Map<String, DailyProgressModel> days = {};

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
  int currentStreak(DateTime today) => 0;

  @override
  int longestStreak() => 0;

  @override
  List<DailyProgressModel> history(DateTime today, int days) => [
    for (var i = days - 1; i >= 0; i--)
      forDay(
        DateTime(
          today.year,
          today.month,
          today.day,
        ).subtract(Duration(days: i)),
      ),
  ];

  @override
  int get totalActiveDays => 0;
}

class FakeTarot implements TarotContract {
  @override
  Future<TarotCardModel?> byId(String id, String languageCode) async =>
      TarotCardModel(
        id: id,
        arcana: TarotArcana.major,
        number: 17,
        name: 'Star-$languageCode',
        keywords: const [],
        upright: '',
        reversed: '',
        question: '',
        yesNo: YesNo.yes,
      );

  @override
  Future<List<TarotCardModel>> deck(String languageCode) async => [];

  @override
  Future<DrawnCard> dailyCard(DateTime d, String s, String l) =>
      throw UnimplementedError();

  @override
  Future<List<DrawnCard>> draw(
    int count,
    String languageCode, {
    bool allowReversed = true,
  }) async => [];
}

class FakeProfile implements ProfileContract {
  FakeProfile([this.current]);

  @override
  UserProfileLocalModel? current;

  @override
  Future<void> save(UserProfileLocalModel profile) async => current = profile;

  @override
  Future<void> syncPending() async {}
}

class FakeMe implements MeContract {
  MePrefsModel savedPrefs = const MePrefsModel();
  LoveTestResultModel? result;
  ShadowDraftModel? draft;
  bool deleted = false;
  bool failDelete = false;

  @override
  Future<MePrefsModel> prefs() async => savedPrefs;

  @override
  Future<void> savePrefs(MePrefsModel prefs) async => savedPrefs = prefs;

  @override
  Future<LoveTestResultModel?> loveTestResult() async => result;

  @override
  Future<void> saveLoveTestResult(LoveTestResultModel r) async => result = r;

  @override
  Future<ShadowDraftModel?> shadowDraft() async => draft;

  @override
  Future<void> saveShadowDraft(ShadowDraftModel? d) async => draft = d;

  @override
  Future<void> deleteAccount() async {
    if (failDelete) throw StateError('nope');
    deleted = true;
  }

  bool signedOut = false;

  @override
  Future<void> signOut() async => signedOut = true;
}
