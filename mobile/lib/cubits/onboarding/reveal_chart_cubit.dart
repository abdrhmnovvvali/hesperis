import '../../core/astro/cosmos/natal_chart.dart';
import '../../core/base/cubit/base_cubit.dart';
import '../../data/contracts/astro/astro_contract.dart';
import '../../data/models/local/user_profile_local_model.dart';

/// Natal chart behind the Big 3 reveal. The page shows on-device values
/// right away; this upgrades them (exact Moon, rising sign) when the server
/// answers. Never blocks onboarding: offline it ends with the on-device
/// chart.
class RevealChartCubit extends BaseCubit<NatalChart> {
  RevealChartCubit(this._astro);

  final AstroContract _astro;

  Future<void> load(UserProfileLocalModel profile) =>
      run(() => _astro.natalChart(profile), requiresNetwork: false);
}
