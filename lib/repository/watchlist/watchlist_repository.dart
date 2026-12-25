import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/api_endpoints.dart';
import '../../core/network/api_client.dart';
import '../../model/watchlist/watchlist_models.dart';
import '../auth/auth_repository.dart';

/// Paths match the API doc. Request and response fields are still ASSUMED.
class WatchlistRepository {
  WatchlistRepository(this._client, this._auth);

  final ApiClient _client;
  final AuthRepository _auth;

  Future<T> _call<T>(Future<T> Function(Map<String, String> h) request) =>
      _auth.authorized(request);

  /// Accepts a bare array or `{data: [...]}`.
  List<Map<String, dynamic>> _list(dynamic json) {
    final data = json is Map ? json['data'] : json;
    if (data is! List) {
      throw const ApiException('Unexpected response from the server.');
    }
    return data.whereType<Map<String, dynamic>>().toList();
  }

  Future<List<Watchlist>> fetchAll() async {
    final json = await _call(
          (h) => _client.getAny(ApiEndpoints.watchlists, headers: h),
    );
    return _list(json).map(Watchlist.fromJson).toList();
  }

  Future<void> create(String name) => _call(
        (h) =>
        _client.postJson(ApiEndpoints.watchlists, {'name': name}, headers: h),
  );

  Future<void> rename(String id, String name) => _call(
        (h) => _client.patchJson(ApiEndpoints.watchlistById(id), {
      'name': name,
    }, headers: h),
  );

  Future<void> delete(String id) => _call(
        (h) => _client.deleteJson(ApiEndpoints.watchlistById(id), headers: h),
  );

  Future<void> addItem(String id, String instrumentId) => _call(
        (h) => _client.postJson(ApiEndpoints.watchlistItems(id), {
      'instrument_id': instrumentId,
    }, headers: h),
  );

  Future<void> removeItem(String id, String instrumentId) => _call(
        (h) => _client.deleteJson(
      ApiEndpoints.watchlistItem(id, instrumentId),
      headers: h,
    ),
  );

  Future<List<WatchInstrument>> search(String query) async {
    final url = Uri.parse(ApiEndpoints.instrumentSearch)
        .replace(queryParameters: {'q': query})
        .toString();
    final json = await _call((h) => _client.getAny(url, headers: h));
    return _list(json).map(WatchInstrument.fromJson).toList();
  }
}

final watchlistRepositoryProvider = Provider<WatchlistRepository>((ref) {
  return WatchlistRepository(
    ref.watch(apiClientProvider),
    ref.watch(authRepositoryProvider),
  );
});