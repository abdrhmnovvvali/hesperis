import '../../contracts/ritual/manifest_contract.dart';
import '../../data_sources/local/ritual/manifest_local_data_source.dart';
import '../../models/local/ritual/manifest_state_model.dart';

class ManifestRepository implements ManifestContract {
  ManifestRepository(this._local);

  final ManifestLocalDataSource _local;

  @override
  Future<ManifestStateModel?> load(ManifestMethod method) =>
      _local.read(method);

  @override
  Future<ManifestStateModel> start(
    ManifestMethod method,
    String intention,
    DateTime today,
  ) async {
    final state = ManifestStateModel.start(method, intention, today);
    await _local.write(state);
    return state;
  }

  @override
  Future<ManifestWriteResult?> write(
    ManifestMethod method,
    DateTime day,
    String text,
  ) async {
    final current = await _local.read(method);
    if (current == null) return null;
    final result = current.record(day, text);
    if (!identical(result.state, current)) await _local.write(result.state);
    return result;
  }

  @override
  Future<void> reset(ManifestMethod method) => _local.delete(method);
}
