import '../../di/locator.dart';
import '../initializer.dart';

/// Must run after `HiveInitializer`: `setupLocator()` opens Hive boxes.
class LocatorInitializer implements Initializer {
  const LocatorInitializer();

  @override
  Future<void> initialize() => setupLocator();
}
