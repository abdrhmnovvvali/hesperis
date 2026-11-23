import 'package:dio/dio.dart';

import '../../../core/controllers/session_controller.dart';
import '../../contracts/account/account_contract.dart';
import '../../data_sources/remote/account/account_remote_data_source.dart';

class AccountRepository implements AccountContract {
  AccountRepository(this._remote);

  final AccountRemoteDataSource _remote;

  @override
  Future<void> deleteRemote() async {
    if (!SessionController.isLoggedIn) return;
    try {
      await _remote.deleteAccount();
    } on DioException catch (e) {
      // 401: the account is already gone server-side.
      if (e.response?.statusCode != 401) rethrow;
    }
  }
}
