import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/services/internet_checker_service.dart';

/// `true` while the device is online.
class ConnectivityCubit extends Cubit<bool> {
  ConnectivityCubit(InternetCheckerService service) : super(true) {
    _subscription = service.statusStream.listen(emit);
  }

  late final StreamSubscription<bool> _subscription;

  @override
  Future<void> close() async {
    await _subscription.cancel();
    return super.close();
  }
}
