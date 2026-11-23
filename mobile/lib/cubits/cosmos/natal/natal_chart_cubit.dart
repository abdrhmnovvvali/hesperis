import '../../../core/astro/cosmos/natal_chart.dart';
import '../../../core/base/cubit/base_cubit.dart';
import '../../../data/contracts/astro/astro_contract.dart';
import '../../../data/contracts/profile/profile_contract.dart';
import '../../../data/models/local/user_profile_local_model.dart';

/// The user's natal chart: server ephemeris (with houses and ascendant
/// when time and place are known), cached for offline use; the on-device
/// approximation when it has never been fetched.
class NatalChartCubit extends BaseCubit<NatalChart> {
  NatalChartCubit(this._astro, this._profiles);

  final AstroContract _astro;
  final ProfileContract _profiles;

  UserProfileLocalModel? get profile => _profiles.current;

  Future<void> load() async {
    final p = profile;
    if (p == null) return;
    await run(() => _astro.natalChart(p), requiresNetwork: false);
  }
}
