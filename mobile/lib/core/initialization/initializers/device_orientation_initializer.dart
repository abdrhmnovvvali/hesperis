import 'package:flutter/services.dart';

import '../initializer.dart';

class DeviceOrientationInitializer implements Initializer {
  const DeviceOrientationInitializer();

  @override
  Future<void> initialize() =>
      SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
}
