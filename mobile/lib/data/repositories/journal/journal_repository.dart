import '../../contracts/journal/journal_contract.dart';
import '../../data_sources/local/journal/journal_local_data_source.dart';
import '../../models/local/journal_entry_model.dart';

class JournalRepository implements JournalContract {
  JournalRepository(this._local);

  final JournalLocalDataSource _local;

  @override
  List<JournalEntryModel> entries({JournalType? type}) =>
      _local.all().where((e) => type == null || e.type == type).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  @override
  JournalEntryModel? byId(String id) => _local.byId(id);

  @override
  Future<JournalEntryModel> save(JournalEntryModel entry) async {
    await _local.write(entry);
    return entry;
  }

  @override
  Future<void> delete(String id) => _local.delete(id);

  @override
  int get count => _local.all().length;
}
