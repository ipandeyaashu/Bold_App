import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/api_endpoints.dart';
import '../../core/network/api_client.dart';
import '../../helper/logger/app_logger.dart';
import '../../model/calls/call_models.dart';
import '../../model/scanner/scanner_models.dart';
import '../auth/auth_repository.dart';

/// Runs fetch quotes in paced batches (>= 1.1 s apart, 50 tokens each), so a
/// big run can take well over the default 20 s.
const kRunTimeout = Duration(seconds: 120);

class ScannerRepository {
  ScannerRepository({required ApiClient client, required AuthRepository auth})
      : _client = client,
        _auth = auth;

  final ApiClient _client;
  final AuthRepository _auth;

  /// GET /api/v1/scanners?page=..&page_size=..
  Future<ScannerListPage> listScanners({int page = 1, int pageSize = 50}) async {
    final url = Uri.parse(ApiEndpoints.liveScanners).replace(queryParameters: {
      'page': '$page',
      'page_size': '$pageSize',
    }).toString();

    final json = await _guard(() => _auth.authorized(
          (headers) => _client.getJson(url, headers: headers),
    ));
    try {
      return ScannerListPage.fromJson(json);
    } on FormatException catch (e, st) {
      AppLogger.e('Scanners: unexpected list response', error: e, stackTrace: st);
      throw const ApiException('Unexpected response from the server.');
    }
  }

  /// GET /api/v1/scanners/{scanner_id}
  Future<ScannerModel> getScanner(String scannerId) async {
    final json = await _guard(() => _auth.authorized(
          (headers) => _client.getJson(
        ApiEndpoints.scannerById(scannerId),
        headers: headers,
      ),
    ));
    try {
      return ScannerModel.fromJson(json);
    } on FormatException catch (e, st) {
      AppLogger.e('Scanners: unexpected detail response', error: e, stackTrace: st);
      throw const ApiException('Unexpected response from the server.');
    }
  }

  /// POST /api/v1/scanners
  Future<ScannerModel> createScanner({
    required String name,
    String? description,
    required ScannerCriteria criteria,
  }) async {
    final body = <String, dynamic>{
      'name': name.trim(),
      if (description != null && description.trim().isNotEmpty)
        'description': description.trim(),
      'criteria': criteria.toJson(),
    };
    final json = await _guard(() => _auth.authorized(
          (headers) => _client.postJson(
        ApiEndpoints.liveScanners,
        body,
        headers: headers,
      ),
    ));
    try {
      return ScannerModel.fromJson(json);
    } on FormatException catch (e, st) {
      AppLogger.e('Scanners: unexpected create response', error: e, stackTrace: st);
      throw const ApiException('Unexpected response from the server.');
    }
  }

  /// PATCH /api/v1/scanners/{scanner_id}
  Future<ScannerModel> updateScanner(
      String scannerId, {
        String? name,
        String? description,
        ScannerCriteria? criteria,
        bool? isActive,
      }) async {
    final body = <String, dynamic>{
      if (name != null) 'name': name.trim(),
      if (description != null)
        'description': description.trim().isEmpty ? null : description.trim(),
      if (criteria != null) 'criteria': criteria.toJson(),
      if (isActive != null) 'is_active': isActive,
    };
    final json = await _guard(() => _auth.authorized(
          (headers) => _client.patchJson(
        ApiEndpoints.scannerById(scannerId),
        body,
        headers: headers,
      ),
    ));
    try {
      return ScannerModel.fromJson(json);
    } on FormatException catch (e, st) {
      AppLogger.e('Scanners: unexpected update response', error: e, stackTrace: st);
      throw const ApiException('Unexpected response from the server.');
    }
  }

  /// DELETE /api/v1/scanners/{scanner_id} (204 No Content)
  Future<void> deleteScanner(String scannerId) async {
    await _guard(() => _auth.authorized(
          (headers) => _client.deleteJson(
        ApiEndpoints.scannerById(scannerId),
        headers: headers,
      ),
    ));
  }

  /// POST /api/v1/scanners/{scanner_id}/run?limit=..
  Future<ScannerRunModel> runScanner(String scannerId, {int limit = 200}) async {
    final url = Uri.parse(ApiEndpoints.scannerRun(scannerId))
        .replace(queryParameters: {'limit': '$limit'})
        .toString();
    final json = await _guard(() => _auth.authorized(
          (headers) => _client.postJson(url, const {},
          headers: headers, timeout: kRunTimeout),
    ));
    try {
      return ScannerRunModel.fromJson(json);
    } on FormatException catch (e, st) {
      AppLogger.e('Scanners: unexpected run response', error: e, stackTrace: st);
      throw const ApiException('Unexpected response from the server.');
    }
  }

  /// GET /api/v1/scanners/{scanner_id}/runs?limit=..
  Future<List<ScannerRunModel>> listRuns(
      String scannerId, {
        int limit = 20,
      }) async {
    final url = Uri.parse(ApiEndpoints.scannerRuns(scannerId))
        .replace(queryParameters: {'limit': '$limit'})
        .toString();
    final list = await _guard(() => _auth.authorized(
          (headers) => _client.getJsonList(url, headers: headers),
    ));
    return list
        .whereType<Map<String, dynamic>>()
        .map(ScannerRunModel.fromJson)
        .toList();
  }

  /// GET /api/v1/scanners/{scanner_id}/calls?page=..&page_size=..&status=..
  Future<CallListPage> listCalls(
      String scannerId, {
        CallStatus? status,
        int page = 1,
        int pageSize = 50,
      }) async {
    final url = Uri.parse(ApiEndpoints.scannerCalls(scannerId))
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
      AppLogger.e('Scanners: unexpected calls response', error: e, stackTrace: st);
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

final scannerRepositoryProvider = Provider<ScannerRepository>((ref) {
  return ScannerRepository(
    client: ref.watch(apiClientProvider),
    auth: ref.watch(authRepositoryProvider),
  );
});