import 'package:hive_ce_flutter/hive_flutter.dart';

import '../initializer.dart';

class HiveInitializer implements Initializer {
  const HiveInitializer();

  @override
  Future<void> initialize() => Hive.initFlutter();
}
