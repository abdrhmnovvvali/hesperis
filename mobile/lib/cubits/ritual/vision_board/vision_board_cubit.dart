import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import '../../../core/astro/cosmos/planets.dart';
import '../../../core/astro/moon_calculator.dart';
import '../../../core/base/cubit/base_cubit.dart';
import '../../../data/contracts/astro/astro_contract.dart';
import '../../../data/contracts/profile/profile_contract.dart';
import '../../../data/models/astro/astro_event_model.dart';
import '../../../data/contracts/ritual/vision_board_contract.dart';
import '../../../data/models/local/ritual/vision_board_model.dart';
import '../../../data/models/local/ritual/vision_poster_info.dart';

class VisionBoardCubit extends BaseCubit<VisionBoardModel> {
  VisionBoardCubit(
    this._contract, {
    this._profile,
    this._astro,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final VisionBoardContract _contract;
  final ProfileContract? _profile;
  final AstroContract? _astro;
  final DateTime Function() _clock;
  final _random = Random();

  Future<void> load() => run(_contract.load, requiresNetwork: false);

  Future<void> _apply(Future<VisionBoardModel> Function() change) async {
    final board = await change();
    if (!isClosed) emit(Success(board));
  }

  Future<void> rename(String title) => _apply(() => _contract.rename(title));

  Future<void> addQuote(String text, VisionCategory category) =>
      _add(VisionItemType.quote, category, text: text);

  Future<void> addGoals(List<String> goals, VisionCategory category) => _add(
    VisionItemType.goals,
    category,
    goals: [
      for (final g in goals)
        if (g.trim().isNotEmpty) VisionGoal(text: g.trim()),
    ],
  );

  Future<void> addMood(
    String caption,
    VisionCategory category,
    int palette, {
    String? photo,
  }) => _add(
    VisionItemType.mood,
    category,
    text: caption,
    palette: palette,
    photo: photo,
  );

  /// How many photos one pick can add.
  static const photosPerPick = 10;

  Future<List<String>> pickPhotos() =>
      _contract.pickPhotos(limit: photosPerPick);

  /// One photo tile per file, all in [category].
  Future<void> addPhotos(List<String> names, VisionCategory category) async {
    for (final name in names) {
      await addMood('', category, 0, photo: name);
    }
  }

  Future<void> discardPhoto(String name) => _contract.discardPhoto(name);

  File photoFile(String name) => _contract.photoFile(name);

  Future<File> saveExport(Uint8List png) => _contract.saveExport(png);

  Future<void> _add(
    VisionItemType type,
    VisionCategory category, {
    String text = '',
    List<VisionGoal> goals = const [],
    int palette = 0,
    String? photo,
  }) {
    final now = DateTime.now();
    return _apply(
      () => _contract.add(
        VisionItemModel(
          id:
              '${now.microsecondsSinceEpoch.toRadixString(36)}'
              '${_random.nextInt(1 << 20).toRadixString(36)}',
          type: type,
          category: category,
          createdAt: now,
          text: text.trim(),
          goals: goals,
          palette: palette,
          photo: photo,
        ),
      ),
    );
  }

  Future<void> remove(String id) => _apply(() => _contract.remove(id));

  Future<void> removeAll(Set<String> ids) =>
      _apply(() => _contract.removeAll(ids));

  Future<void> toggleGoal(String itemId, int index) =>
      _apply(() => _contract.toggleGoal(itemId, index));

  /// Name, signs and the next New Moon for the share templates. Never
  /// touches the network: cached server data or on-device math.
  Future<VisionPosterInfo> posterInfo() async {
    final now = _clock();
    final profile = _profile?.current;
    final chart = profile == null
        ? null
        : await _astro?.cachedNatalChart(profile);
    return VisionPosterInfo(
      name: profile?.name,
      sun: profile?.sunSign,
      moon: profile == null
          ? null
          : chart?.of(Planet.moon).sign ??
                MoonCalculator.sign(profile.birthMoment.toUtc()),
      rising: chart?.ascendant?.sign,
      nextNewMoon: await _nextNewMoon(now),
    );
  }

  Future<DateTime> _nextNewMoon(DateTime now) async {
    final astro = _astro;
    if (astro != null) {
      for (var i = 0; i < 2; i++) {
        final m = DateTime.utc(now.year, now.month + i);
        final events = await astro.calendar(m.year, m.month, cachedOnly: true);
        for (final e in events ?? const []) {
          if (e.type == AstroEventType.newMoon && e.at.isAfter(now)) {
            return e.at.toLocal();
          }
        }
      }
    }
    final age = MoonCalculator.age(now.toUtc());
    final days = MoonCalculator.synodicMonth - age;
    return now.add(Duration(minutes: (days * 24 * 60).round()));
  }
}
