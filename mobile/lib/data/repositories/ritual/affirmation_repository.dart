import '../../contracts/ritual/affirmation_contract.dart';
import '../../data_sources/local/ritual/affirmation_content.dart';
import '../../data_sources/local/ritual/affirmation_favorites_data_source.dart';

class AffirmationRepository implements AffirmationContract {
  AffirmationRepository(this._favorites);

  final AffirmationFavoritesDataSource _favorites;

  @override
  List<Affirmation> byCategory(
    AffirmationCategory category,
    String languageCode,
  ) => AffirmationContent.forCategory(category, languageCode);

  @override
  Future<Set<String>> favorites() => _favorites.read();

  @override
  Future<Set<String>> toggleFavorite(String id) async {
    final current = await _favorites.read();
    final next = {...current};
    if (!next.remove(id)) next.add(id);
    await _favorites.write(next);
    return next;
  }
}
