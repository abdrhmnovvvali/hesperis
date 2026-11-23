import '../../../../core/base/hive/keyed_hive.dart';
import '../../../models/local/journal_entry_model.dart';

/// Backed by an AES-encrypted Hive box (see EncryptionKeyService).
class JournalLocalDataSource {
  JournalLocalDataSource(this._hive);

  final KeyedHive<JournalEntryModel> _hive;

  List<JournalEntryModel> all() => _hive.values();

  JournalEntryModel? byId(String id) => _hive.get(id);

  Future<void> write(JournalEntryModel entry) => _hive.put(entry.id, entry);

  Future<void> delete(String id) => _hive.delete(id);
}
