/// One initialization concern (Strategy pattern). See `AppInitializer`.
abstract interface class Initializer {
  Future<void> initialize();
}
