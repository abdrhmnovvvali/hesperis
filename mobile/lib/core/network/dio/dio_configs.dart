import '../../constants/app_durations.dart';

class DioConfigs {
  const DioConfigs._();

  static const timeout = AppDurations.s20;
  static const headers = {
    'Accept': 'application/json',
    'Content-Type': 'application/json',
  };
}
