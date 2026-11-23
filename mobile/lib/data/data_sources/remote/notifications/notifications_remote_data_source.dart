import 'package:dio/dio.dart';

import '../../../../core/constants/endpoints.dart';
import '../../../models/notifications/notification_settings_model.dart';
import '../../../models/notifications/push_models.dart';

class NotificationsRemoteDataSource {
  NotificationsRemoteDataSource(this._dio);

  final Dio _dio;

  /// `PUT /me/devices` — registers / refreshes this install's FCM token.
  Future<void> putDevice(String token, PushPlatform platform) => _dio.put<void>(
    Endpoints.meDevices,
    data: {'token': token, 'platform': platform.name},
  );

  /// `DELETE /me/devices` — the server stops sending to [token].
  Future<void> deleteDevice(String token) =>
      _dio.delete<void>(Endpoints.meDevices, data: {'token': token});

  /// `GET /me/notifications`.
  Future<NotificationSettingsModel> getSettings() async {
    final res = await _dio.get<Map<String, dynamic>>(Endpoints.meNotifications);
    return NotificationSettingsModel.fromJson(res.data);
  }

  /// `PATCH /me/notifications` — returns the full saved object.
  Future<NotificationSettingsModel> patchSettings(
    NotificationSettingsModel settings,
  ) async {
    final res = await _dio.patch<Map<String, dynamic>>(
      Endpoints.meNotifications,
      data: settings.toJson(),
    );
    return NotificationSettingsModel.fromJson(res.data);
  }
}
