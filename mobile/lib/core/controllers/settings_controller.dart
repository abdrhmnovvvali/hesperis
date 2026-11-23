import '../../data/models/local/settings_local_model.dart';
import '../base/hive/base_hive.dart';
import '../di/locator.dart';

class SettingsController {
  const SettingsController._();

  static BaseHive<SettingsLocalModel> get _source =>
      locator<BaseHive<SettingsLocalModel>>();

  static SettingsLocalModel get settings =>
      _source.getData() ?? const SettingsLocalModel();

  static String get language => settings.language;
  static bool get onboardCompleted => settings.onboardCompleted;

  static Future<void> save(SettingsLocalModel model) => _source.saveData(model);
}
