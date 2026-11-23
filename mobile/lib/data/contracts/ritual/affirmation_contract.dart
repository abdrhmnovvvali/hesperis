import '../../data_sources/local/ritual/affirmation_content.dart';

abstract interface class AffirmationContract {
  List<Affirmation> byCategory(
    AffirmationCategory category,
    String languageCode,
  );

  Future<Set<String>> favorites();

  /// Adds or removes [id]; returns the new set.
  Future<Set<String>> toggleFavorite(String id);
}
