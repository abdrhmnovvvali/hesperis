import '../../../../core/base/hive/base_hive.dart';
import '../../../models/local/user_profile_local_model.dart';

class ProfileLocalDataSource {
  ProfileLocalDataSource(this._hive);

  final BaseHive<UserProfileLocalModel> _hive;

  UserProfileLocalModel? read() => _hive.getData();

  Future<bool> write(UserProfileLocalModel profile) => _hive.saveData(profile);
}
