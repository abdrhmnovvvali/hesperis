import '../../../core/base/cubit/base_cubit.dart';
import '../../../data/contracts/cosmos/cosmos_contract.dart';
import '../../../data/contracts/profile/profile_contract.dart';
import '../../../data/models/cosmos/numerology_reading.dart';
import '../../../data/models/local/user_profile_local_model.dart';

class NumerologyCubit extends BaseCubit<NumerologyReading> {
  NumerologyCubit(this._cosmos, this._profiles, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final CosmosContract _cosmos;
  final ProfileContract _profiles;
  final DateTime Function() _now;

  UserProfileLocalModel? get profile => _profiles.current;

  Future<void> load(String languageCode) async {
    final p = profile;
    if (p == null) return;
    await run(
      () => _cosmos.numerology(p.birthDate, _now(), languageCode),
      requiresNetwork: false,
    );
  }

  (String, String) angel(int number, String languageCode) =>
      _cosmos.angelNumber(number, languageCode);
}
