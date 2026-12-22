import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/api_endpoints.dart';
import '../../core/network/api_client.dart';
import '../../helper/logger/app_logger.dart';
import '../../model/home/home_data.dart';
import '../auth/auth_repository.dart';

class HomeRepository {
  HomeRepository({required ApiClient client, required AuthRepository auth})
      : _client = client,
        _auth = auth;

  final ApiClient _client;
  final AuthRepository _auth;

  /// GET /api/v1/home
  Future<HomeData> fetchHome() async {
    final Map<String, dynamic> json;
    try {
      json = await _auth.authorized(
            (headers) => _client.getJson(ApiEndpoints.home, headers: headers),
      );
    } on ApiException catch (e) {
      if (e.isUnauthorized) {
        throw const ApiException('Session expired. Please log in again.',
            statusCode: 401);
      }
      rethrow;
    }
    try {
      return HomeData.fromJson(json);
    } on FormatException catch (e, st) {
      AppLogger.e('Home: unexpected response shape', error: e, stackTrace: st);
      throw const ApiException('Unexpected response from the server.');
    }
  }
}

final homeRepositoryProvider = Provider<HomeRepository>((ref) {
  return HomeRepository(
    client: ref.watch(apiClientProvider),
    auth: ref.watch(authRepositoryProvider),
  );
});