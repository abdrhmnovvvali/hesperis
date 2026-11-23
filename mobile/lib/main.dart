import 'dart:async';

import 'core/helpers/app_sentry.dart';
import 'core/helpers/logger.dart';
import 'core/initialization/app_initializer.dart';
import 'presentation/app.dart';

void main() => runZonedGuarded(() => AppInitializer.run(const HesperisApp()), (
  error,
  stack,
) {
  log.error('Unhandled: $error');
  AppSentry.captureError(error, stack);
});
