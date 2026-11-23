import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/app_durations.dart';
import '../../../core/controllers/settings_controller.dart';

enum SplashState { splash, onboard, main }

class SplashCubit extends Cubit<SplashState> {
  SplashCubit() : super(SplashState.splash);

  Future<void> waitSplash() async {
    await Future<void>.delayed(AppDurations.s1);
    if (isClosed) return;
    emit(
      SettingsController.onboardCompleted
          ? SplashState.main
          : SplashState.onboard,
    );
  }
}
