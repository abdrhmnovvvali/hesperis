import 'package:flutter_timezone/flutter_timezone.dart';

import '../../../../core/helpers/logger.dart';

/// The device's IANA time zone (`Asia/Baku`). Read on every sync because
/// people travel.
class DeviceTimezoneDataSource {
  DeviceTimezoneDataSource([Future<String> Function()? read])
    : _read = read ?? _platform;

  final Future<String> Function() _read;

  static Future<String> _platform() async =>
      (await FlutterTimezone.getLocalTimezone()).identifier;

  /// `null` when the platform can't tell.
  Future<String?> current() async {
    try {
      final zone = await _read();
      return zone.isEmpty ? null : zone;
    } catch (e) {
      log.warning('Time zone unavailable: $e');
      return null;
    }
  }
}
