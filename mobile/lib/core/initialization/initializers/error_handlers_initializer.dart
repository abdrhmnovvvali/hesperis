import 'package:flutter/foundation.dart';

import '../../helpers/app_sentry.dart';
import '../../helpers/logger.dart';
import '../initializer.dart';

class ErrorHandlersInitializer implements Initializer {
  const ErrorHandlersInitializer();

  @override
  Future<void> initialize() async {
    FlutterError.onError = (details) {
      log.error('FlutterError: ${details.exception}');
      AppSentry.captureError(details.exception, details.stack);
    };

    PlatformDispatcher.instance.onError = (error, stack) {
      log.error('PlatformDispatcher: $error');
      AppSentry.captureError(error, stack);
      return true;
    };
  }
}
