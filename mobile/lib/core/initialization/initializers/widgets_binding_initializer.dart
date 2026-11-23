import 'package:sentry_flutter/sentry_flutter.dart';

import '../initializer.dart';

class WidgetsBindingInitializer implements Initializer {
  const WidgetsBindingInitializer();

  @override
  Future<void> initialize() async =>
      SentryWidgetsFlutterBinding.ensureInitialized();
}
