import '../../models/local/ritual/manifest_state_model.dart';

abstract interface class ManifestContract {
  /// Current run for [method], or null when no intention is set.
  Future<ManifestStateModel?> load(ManifestMethod method);

  /// Starts a fresh run (replaces any existing one).
  Future<ManifestStateModel> start(
    ManifestMethod method,
    String intention,
    DateTime today,
  );

  /// Records one writing for [day]. Returns the state unchanged when there
  /// is no run or the day is already complete.
  Future<ManifestWriteResult?> write(
    ManifestMethod method,
    DateTime day,
    String text,
  );

  Future<void> reset(ManifestMethod method);
}
