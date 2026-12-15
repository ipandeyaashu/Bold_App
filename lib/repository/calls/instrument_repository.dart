import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/api_endpoints.dart';
import '../../core/network/api_client.dart';
import '../../helper/logger/app_logger.dart';
import '../../model/calls/call_models.dart';
import '../auth/auth_repository.dart';

class InstrumentRepository {
  InstrumentRepository({required ApiClient client, required AuthRepository auth})
      : _client = client,
        _auth = auth;

  final ApiClient _client;
  final AuthRepository _auth;

  /// GET /api/v1/instruments/{instrument_id}
  Future<InstrumentDetailModel> getInstrument(String instrumentId) async {
    final json = await _guard(() => _auth.authorized(
          (headers) => _client.getJson(
            ApiEndpoints.instrumentById(instrumentId),
            headers: headers,
          ),
        ));
    try {
      return InstrumentDetailModel.fromJson(json);
    } on FormatException catch (e, st) {
      AppLogger.e('Instrument: unexpected detail response',
          error: e, stackTrace: st);
      throw const ApiException('Unexpected response from the server.');
    }
  }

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

final instrumentRepositoryProvider = Provider<InstrumentRepository>((ref) {
  return InstrumentRepository(
    client: ref.watch(apiClientProvider),
    auth: ref.watch(authRepositoryProvider),
  );
});
