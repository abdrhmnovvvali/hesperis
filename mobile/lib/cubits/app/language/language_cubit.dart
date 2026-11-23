import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/controllers/settings_controller.dart';
import '../../../data/contracts/notifications/notifications_contract.dart';

class LanguageCubit extends Cubit<Locale> {
  LanguageCubit([this._notifications])
    : super(Locale(SettingsController.language));

  final NotificationsContract? _notifications;

  Future<void> change(String languageCode) async {
    await SettingsController.save(
      SettingsController.settings.copyWith(language: languageCode),
    );
    emit(Locale(languageCode));
    // Pushes are written in the app language.
    unawaited(_notifications?.syncSettings());
  }
}
