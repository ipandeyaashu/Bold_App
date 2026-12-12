import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/network/api_client.dart';
import '../../helper/logger/app_logger.dart';
import '../../model/research/research_call.dart';
import '../auth/auth_repository.dart';

class ResearchRepository {
  ResearchRepository({required ApiClient client, required AuthRepository auth})
      : _client = client,
        _auth = auth;

  final ApiClient _client;
  final AuthRepository _auth;

  /// GET {endpoint}?status=live|exited&instrument_type=...&page=..&page_size=..
  ///
  /// [endpoint] is one of ApiEndpoints.instrumentsEquity / Fo / Commodities.
  /// A 403 (no subscription) is passed on as an [ApiException] so the caller
  /// can show the "Subscribe to unlock" card.
  Future<List<ResearchCall>> fetchCalls({
    required String endpoint,
    required CallStatus status,
    String? instrumentTypes, // e.g. "OPTIDX,OPTSTK"
    int page = 1,
    int pageSize = 50,
  }) async {
    final url = Uri.parse(endpoint).replace(queryParameters: {
      'status': status.apiValue,
      if (instrumentTypes != null) 'instrument_type': instrumentTypes,
      'page': '$page',
      'page_size': '$pageSize',
    }).toString();

    final json = await _guard(() => _auth.authorized(
          (headers) => _client.getJson(url, headers: headers),
    ));
    try {
      return ResearchCallsPage.fromJson(json).calls;
    } on FormatException catch (e, st) {
      AppLogger.e('Research: unexpected response shape',
          error: e, stackTrace: st);
      throw const ApiException('Unexpected response from the server.');
    }
  }

  /// The client's default 401 text is about login; here it means the token
  /// is no longer valid.
  Future<T> _guard<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on ApiException catch (e) {
      if (e.isUnauthorized) {
        throw const ApiException(
          'Session expired. Please log in again.',
          statusCode: 401,
        );
      }
      rethrow;
    }
  }
}

final researchRepositoryProvider = Provider<ResearchRepository>((ref) {
  return ResearchRepository(
    client: ref.watch(apiClientProvider),
    auth: ref.watch(authRepositoryProvider),
  );
});