import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/api_endpoints.dart';
import '../../core/network/api_client.dart';
import '../../helper/logger/app_logger.dart';
import '../../model/algo/algo_models.dart';
import '../../model/calls/call_models.dart';
import '../auth/auth_repository.dart';

class AlgoRepository {
  AlgoRepository({required ApiClient client, required AuthRepository auth})
      : _client = client,
        _auth = auth;

  final ApiClient _client;
  final AuthRepository _auth;

  /// GET /api/v1/algos?page=..&page_size=..
  Future<AlgoListPage> listAlgos({int page = 1, int pageSize = 50}) async {
    final url = Uri.parse(ApiEndpoints.liveAlgos).replace(queryParameters: {
      'page': '$page',
      'page_size': '$pageSize',
    }).toString();

    final json = await _guard(() => _auth.authorized(
          (headers) => _client.getJson(url, headers: headers),
        ));
    try {
      return AlgoListPage.fromJson(json);
    } on FormatException catch (e, st) {
      AppLogger.e('Algos: unexpected list response', error: e, stackTrace: st);
      throw const ApiException('Unexpected response from the server.');
    }
  }

  /// GET /api/v1/algos/{algo_id}
  Future<AlgoModel> getAlgo(String algoId) async {
    final json = await _guard(() => _auth.authorized(
          (headers) => _client.getJson(
            ApiEndpoints.algoById(algoId),
            headers: headers,
          ),
        ));
    try {
      return AlgoModel.fromJson(json);
    } on FormatException catch (e, st) {
      AppLogger.e('Algos: unexpected detail response', error: e, stackTrace: st);
      throw const ApiException('Unexpected response from the server.');
    }
  }

  /// POST /api/v1/algos
  Future<AlgoModel> createAlgo({
    required String name,
    String? description,
    required String scannerId,
    required AlgoConfig config,
  }) async {
    final body = <String, dynamic>{
      'name': name.trim(),
      if (description != null && description.trim().isNotEmpty)
        'description': description.trim(),
      'scanner_id': scannerId,
      'config': config.toJson(),
    };
    final json = await _guard(() => _auth.authorized(
          (headers) => _client.postJson(
            ApiEndpoints.liveAlgos,
            body,
            headers: headers,
          ),
        ));
    try {
      return AlgoModel.fromJson(json);
    } on FormatException catch (e, st) {
      AppLogger.e('Algos: unexpected create response', error: e, stackTrace: st);
      throw const ApiException('Unexpected response from the server.');
    }
  }

  /// PATCH /api/v1/algos/{algo_id}
  Future<AlgoModel> updateAlgo(
    String algoId, {
    String? name,
    String? description,
    String? scannerId,
    AlgoConfig? config,
    bool? isActive,
  }) async {
    final body = <String, dynamic>{
      if (name != null) 'name': name.trim(),
      if (description != null)
        'description': description.trim().isEmpty ? null : description.trim(),
      if (scannerId != null) 'scanner_id': scannerId,
      if (config != null) 'config': config.toJson(),
      if (isActive != null) 'is_active': isActive,
    };
    final json = await _guard(() => _auth.authorized(
          (headers) => _client.patchJson(
            ApiEndpoints.algoById(algoId),
            body,
            headers: headers,
          ),
        ));
    try {
      return AlgoModel.fromJson(json);
    } on FormatException catch (e, st) {
      AppLogger.e('Algos: unexpected update response', error: e, stackTrace: st);
      throw const ApiException('Unexpected response from the server.');
    }
  }

  /// DELETE /api/v1/algos/{algo_id} (204 No Content)
  Future<void> deleteAlgo(String algoId) async {
    await _guard(() => _auth.authorized(
          (headers) => _client.deleteJson(
            ApiEndpoints.algoById(algoId),
            headers: headers,
          ),
        ));
  }

  /// POST /api/v1/algos/{algo_id}/activate
  Future<AlgoModel> activateAlgo(String algoId) async {
    final json = await _guard(() => _auth.authorized(
          (headers) => _client.postJson(
            ApiEndpoints.algoActivate(algoId),
            const {},
            headers: headers,
          ),
        ));
    try {
      return AlgoModel.fromJson(json);
    } on FormatException catch (e, st) {
      AppLogger.e('Algos: unexpected activate response', error: e, stackTrace: st);
      throw const ApiException('Unexpected response from the server.');
    }
  }

  /// POST /api/v1/algos/{algo_id}/pause
  Future<AlgoModel> pauseAlgo(String algoId) async {
    final json = await _guard(() => _auth.authorized(
          (headers) => _client.postJson(
            ApiEndpoints.algoPause(algoId),
            const {},
            headers: headers,
          ),
        ));
    try {
      return AlgoModel.fromJson(json);
    } on FormatException catch (e, st) {
      AppLogger.e('Algos: unexpected pause response', error: e, stackTrace: st);
      throw const ApiException('Unexpected response from the server.');
    }
  }

  /// POST /api/v1/algos/{algo_id}/run?limit=..
  Future<AlgoRunModel> runAlgo(String algoId, {int limit = 200}) async {
    final url = Uri.parse(ApiEndpoints.algoRun(algoId))
        .replace(queryParameters: {'limit': '$limit'})
        .toString();
    final json = await _guard(() => _auth.authorized(
          (headers) => _client.postJson(url, const {}, headers: headers),
        ));
    try {
      return AlgoRunModel.fromJson(json);
    } on FormatException catch (e, st) {
      AppLogger.e('Algos: unexpected run response', error: e, stackTrace: st);
      throw const ApiException('Unexpected response from the server.');
    }
  }

  /// GET /api/v1/algos/{algo_id}/runs?limit=..
  Future<List<AlgoRunModel>> listRuns(String algoId, {int limit = 20}) async {
    final url = Uri.parse(ApiEndpoints.algoRuns(algoId))
        .replace(queryParameters: {'limit': '$limit'})
        .toString();
    final list = await _guard(() => _auth.authorized(
          (headers) => _client.getJsonList(url, headers: headers),
        ));
    return list
        .whereType<Map<String, dynamic>>()
        .map(AlgoRunModel.fromJson)
        .toList();
  }

  /// GET /api/v1/algos/{algo_id}/calls?page=..&page_size=..&status=..
  Future<CallListPage> listCalls(
    String algoId, {
    CallStatus? status,
    int page = 1,
    int pageSize = 50,
  }) async {
    final url = Uri.parse(ApiEndpoints.algoCalls(algoId))
        .replace(queryParameters: {
          'page': '$page',
          'page_size': '$pageSize',
          if (status != null) 'status': status.apiValue,
        })
        .toString();
    final json = await _guard(() => _auth.authorized(
          (headers) => _client.getJson(url, headers: headers),
        ));
    try {
      return CallListPage.fromJson(json);
    } on FormatException catch (e, st) {
      AppLogger.e('Algos: unexpected calls response', error: e, stackTrace: st);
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

final algoRepositoryProvider = Provider<AlgoRepository>((ref) {
  return AlgoRepository(
    client: ref.watch(apiClientProvider),
    auth: ref.watch(authRepositoryProvider),
  );
});
