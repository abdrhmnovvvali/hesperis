import 'package:equatable/equatable.dart';

import '../../../core/astro/moon_calculator.dart';
import '../../../core/astro/zodiac.dart';
import '../../../core/base/cubit/base_cubit.dart';
import '../../../data/contracts/astro/astro_contract.dart';
import '../../../data/contracts/journal/journal_contract.dart';
import '../../../data/contracts/ritual/manifest_contract.dart';
import '../../../data/contracts/ritual/vision_board_contract.dart';
import '../../../data/data_sources/local/ritual/moon_cycle.dart';
import '../../../data/models/astro/astro_event_model.dart';
import '../../../data/models/local/journal_entry_model.dart';
import '../../../data/models/local/ritual/manifest_state_model.dart';
import '../lunations.dart';

/// Everything the Ritual tab root shows.
class RitualHomeData extends Equatable {
  const RitualHomeData({
    required this.now,
    required this.phase,
    required this.illumination,
    required this.sign,
    required this.previousNewMoon,
    required this.nextNewMoon,
    required this.previousFullMoon,
    required this.nextFullMoon,
    this.manifest369,
    this.visionItems = 0,
    this.intentionSet = false,
    this.released = false,
    this.exactLunations = false,
  });

  final DateTime now;
  final MoonPhase phase;
  final double illumination;
  final ZodiacSign sign;
  final DateTime previousNewMoon;
  final DateTime nextNewMoon;
  final DateTime previousFullMoon;
  final DateTime nextFullMoon;
  final ManifestStateModel? manifest369;
  final int visionItems;

  /// An intention was set since the last New Moon.
  final bool intentionSet;

  /// The Full Moon release was done since the last Full Moon.
  final bool released;

  /// New / Full Moon times come from the server calendar (else on-device).
  final bool exactLunations;

  /// The Full Moon a ritual refers to: the last one if it was at most 3
  /// days ago, otherwise the next one.
  DateTime get ritualFullMoon =>
      MoonCycle.daysBetween(previousFullMoon, now) <= 3
      ? previousFullMoon
      : nextFullMoon;

  /// Waxing half of the cycle: last event was a New Moon.
  bool get waxing => previousNewMoon.isAfter(previousFullMoon);

  int get daysToNextEvent =>
      MoonCycle.daysBetween(now, waxing ? nextFullMoon : nextNewMoon);

  @override
  List<Object?> get props => [
    now,
    phase,
    illumination,
    sign,
    previousNewMoon,
    nextNewMoon,
    previousFullMoon,
    nextFullMoon,
    manifest369,
    visionItems,
    intentionSet,
    released,
    exactLunations,
  ];
}

class RitualHomeCubit extends BaseCubit<RitualHomeData> {
  RitualHomeCubit(
    this._manifest,
    this._vision,
    this._journal,
    this._astro, {
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final ManifestContract _manifest;
  final VisionBoardContract _vision;
  final JournalContract _journal;
  final AstroContract _astro;
  final DateTime Function() _clock;

  /// Shows cached / on-device lunations at once, then upgrades to the
  /// server calendar in the background when it wasn't cached yet.
  Future<void> load({bool silent = false}) async {
    await run(
      () => _build(network: false),
      requiresNetwork: false,
      showLoading: !silent && data == null,
    );
    if (data?.exactLunations ?? true) return;
    await run(
      () => _build(network: true),
      requiresNetwork: false,
      showLoading: false,
    );
  }

  Future<RitualHomeData> _build({required bool network}) async {
    final now = _clock();
    final utc = now.toUtc();
    final exact = await Lunations.around(_astro, utc, cachedOnly: !network);
    final prevNew =
        exact?.previous(AstroEventType.newMoon, utc) ??
        MoonCycle.previousNewMoon(utc);
    final prevFull =
        exact?.previous(AstroEventType.fullMoon, utc) ??
        MoonCycle.previousFullMoon(utc);
    final manifest = await _manifest.load(ManifestMethod.m369);
    final board = await _vision.load();
    final journal = _journal.entries();
    final intentionSet =
        journal.any(
          (e) =>
              e.type == JournalType.intention &&
              !e.createdAt.toUtc().isBefore(prevNew),
        ) ||
        (manifest != null &&
            manifest.startedOn.compareTo(
                  ManifestStateModel.dayKey(prevNew.toLocal()),
                ) >=
                0);
    final released = journal.any(
      (e) =>
          e.moonPhase == MoonPhase.fullMoon.name &&
          e.createdAt.toUtc().isAfter(
            prevFull.subtract(const Duration(days: 2)),
          ),
    );
    return RitualHomeData(
      now: now,
      phase: MoonCalculator.phase(utc),
      illumination: MoonCalculator.illumination(utc),
      sign: MoonCalculator.sign(utc),
      previousNewMoon: prevNew,
      nextNewMoon:
          exact?.next(AstroEventType.newMoon, utc) ??
          MoonCycle.nextNewMoon(utc),
      previousFullMoon: prevFull,
      nextFullMoon:
          exact?.next(AstroEventType.fullMoon, utc) ??
          MoonCycle.nextFullMoon(utc),
      manifest369: manifest,
      visionItems: board.items.length,
      intentionSet: intentionSet,
      released: released,
      exactLunations: exact != null,
    );
  }
}
