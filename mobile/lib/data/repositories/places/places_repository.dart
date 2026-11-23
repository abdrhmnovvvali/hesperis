import 'dart:async';

import '../../../core/helpers/logger.dart';
import '../../contracts/places/places_contract.dart';
import '../../contracts/session/session_contract.dart';
import '../../data_sources/remote/places/places_remote_data_source.dart';
import '../../models/places/place_model.dart';

/// Birth place search. Server only — there is no offline gazetteer; the
/// caller lets the user keep free text when this returns null.
class PlacesRepository implements PlacesContract {
  PlacesRepository(this._remote, this._session);

  final PlacesRemoteDataSource _remote;
  final SessionContract _session;
  final Map<String, List<PlaceModel>> _cache = {};

  static const _timeout = Duration(seconds: 8);
  static const _maxLength = 60;

  @override
  Future<List<PlaceModel>?> search(String query, String languageCode) async {
    var q = query.trim();
    if (q.length < PlacesContract.minQueryLength) return const [];
    if (q.length > _maxLength) q = q.substring(0, _maxLength);
    final key = '${q.toLowerCase()}|$languageCode';
    final cached = _cache[key];
    if (cached != null) return cached;
    try {
      if (!await _session.ensureSession().timeout(_timeout)) return null;
      final places = await _remote.search(q, languageCode).timeout(_timeout);
      return _cache[key] = places;
    } catch (e) {
      log.warning('Place search failed: $e');
      return null;
    }
  }
}
