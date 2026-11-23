import 'package:hesperis/core/astro/cosmos/natal_chart.dart';
import 'package:hesperis/data/contracts/astro/astro_contract.dart';
import 'package:hesperis/data/models/astro/astro_event_model.dart';
import 'package:hesperis/data/models/astro/sky_model.dart';
import 'package:hesperis/data/models/local/user_profile_local_model.dart';

/// In-memory [AstroContract]. By default it behaves like an offline device
/// with an empty cache (on-device chart, no sky, no calendar).
class FakeAstro implements AstroContract {
  FakeAstro({
    this.chart,
    this.skyModel,
    Map<String, List<AstroEventModel>>? months,
  }) : months = months ?? {};

  /// Server chart to return (null = offline).
  NatalChart? chart;
  SkyModel? skyModel;

  /// "YYYY-M" → events.
  final Map<String, List<AstroEventModel>> months;
  final calls = <String>[];

  @override
  Future<NatalChart> natalChart(UserProfileLocalModel profile) async {
    calls.add('natal');
    return chart ??
        NatalChart.compute(
          profile.birthMoment,
          timeKnown: profile.knowsBirthTime,
        );
  }

  @override
  Future<NatalChart?> cachedNatalChart(UserProfileLocalModel profile) async =>
      chart;

  @override
  Future<SkyModel?> sky(DateTime at) async => skyModel;

  @override
  Future<List<AstroEventModel>?> calendar(
    int year,
    int month, {
    bool cachedOnly = false,
  }) async {
    final d = DateTime.utc(year, month);
    calls.add('calendar ${d.year}-${d.month}${cachedOnly ? ' cached' : ''}');
    return months['${d.year}-${d.month}'];
  }
}
