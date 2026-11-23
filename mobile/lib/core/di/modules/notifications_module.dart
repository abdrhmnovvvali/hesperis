import 'package:get_it/get_it.dart';

import '../../../data/contracts/notifications/notifications_contract.dart';
import '../../../data/data_sources/local/notifications/device_timezone_data_source.dart';
import '../../../data/data_sources/remote/notifications/notifications_remote_data_source.dart';
import '../../../data/data_sources/remote/notifications/push_data_source.dart';
import '../../../data/repositories/notifications/notifications_repository.dart';

/// Push notifications (FCM token + server-scheduled reminders).
void registerNotificationsModule(GetIt locator) {
  locator
    ..registerLazySingleton<PushDataSource>(FirebasePushDataSource.new)
    ..registerLazySingleton(() => NotificationsRemoteDataSource(locator()))
    ..registerLazySingleton(DeviceTimezoneDataSource.new)
    ..registerLazySingleton<NotificationsContract>(
      () => NotificationsRepository(
        locator(),
        locator(),
        locator(),
        locator(),
        locator(),
      ),
    );
}
