import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:rxdart/rxdart.dart';

class InternetCheckerService {
  InternetCheckerService([Connectivity? connectivity])
    : _connectivity = connectivity ?? Connectivity() {
    _subscription = _connectivity.onConnectivityChanged.listen(
      (result) => _status.add(_isOnline(result)),
    );
    hasInternetConnection().then(_status.add);
  }

  final Connectivity _connectivity;
  final _status = BehaviorSubject<bool>.seeded(true);
  late final StreamSubscription<List<ConnectivityResult>> _subscription;

  Stream<bool> get statusStream => _status.stream.distinct();

  Future<bool> hasInternetConnection() async =>
      _isOnline(await _connectivity.checkConnectivity());

  bool _isOnline(List<ConnectivityResult> result) =>
      !result.contains(ConnectivityResult.none);

  Future<void> dispose() async {
    await _subscription.cancel();
    await _status.close();
  }
}
