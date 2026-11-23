import 'package:flutter/widgets.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

import '../../helpers/app_sentry.dart';
import '../../helpers/configs.dart';
import '../initializer.dart';

/// Final step: calls `runApp`, wrapped in Sentry when a DSN is provided.
///
/// Privacy: journals and birth data are sensitive, so PII and screenshots
/// are never sent.
class SentryInitializer implements Initializer {
  const SentryInitializer(this._app);

  final Widget _app;

  @override
  Future<void> initialize() async {
    if (!AppSentry.isEnabled) return runApp(_app);

    await SentryFlutter.init((options) {
      options.dsn = Configs.sentryDsn;
      options.environment = Configs.env;
      options.tracesSampleRate = Configs.isProd ? 0.2 : 1.0;
      options.sendDefaultPii = false;
      options.attachScreenshot = false;
    }, appRunner: () => runApp(SentryWidget(child: _app)));
  }
}
