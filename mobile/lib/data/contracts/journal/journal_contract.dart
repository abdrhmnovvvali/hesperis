import '../../models/local/journal_entry_model.dart';

abstract interface class JournalContract {
  /// Newest first; optionally filtered by [type].
  List<JournalEntryModel> entries({JournalType? type});

  JournalEntryModel? byId(String id);

  Future<JournalEntryModel> save(JournalEntryModel entry);

  Future<void> delete(String id);

  int get count;
}
