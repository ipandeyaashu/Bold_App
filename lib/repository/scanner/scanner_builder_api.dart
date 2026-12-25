import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/api_endpoints.dart';
import '../../core/network/api_client.dart';
import '../auth/auth_repository.dart';
import 'scanner_repository.dart' show kRunTimeout;

/// Calls used by the scan builder. Payloads are kept as maps because the
/// OpenAPI file does not define their shape.
class ScannerBuilderApi {
  ScannerBuilderApi(this._client, this._auth);

  final ApiClient _client;
  final AuthRepository _auth;

  Future<List<Map<String, dynamic>>> presets() =>
      _data('${ApiEndpoints.liveScanners}/presets');

  Future<List<Map<String, dynamic>>> fields() =>
      _data('${ApiEndpoints.liveScanners}/fields');

  /// Runs unsaved conditions.
  Future<Map<String, dynamic>> preview(Map<String, dynamic> criteria) =>
      _auth.authorized((headers) => _client.postJson(
        '${ApiEndpoints.liveScanners}/preview',
        {'criteria': criteria},
        headers: headers,
        timeout: kRunTimeout,
      ));

  /// The full scanner, including the saved rules inside `criteria`.
  Future<Map<String, dynamic>> scanner(String id) => _auth.authorized(
        (headers) => _client.getJson(ApiEndpoints.scannerById(id),
        headers: headers),
  );

  /// Creates a scan, or updates it when [id] is given. Returns its id.
  Future<String?> save(Map<String, dynamic> body, {String? id}) async {
    final json = await _auth.authorized((headers) => id == null
        ? _client.postJson(ApiEndpoints.liveScanners, body, headers: headers)
        : _client.patchJson(ApiEndpoints.scannerById(id), body,
        headers: headers));
    return json['id']?.toString();
  }

  Future<List<Map<String, dynamic>>> _data(String url) async {
    final json = await _auth
        .authorized((headers) => _client.getJson(url, headers: headers));
    final raw = json['data'];
    return raw is List
        ? raw
        .whereType<Map>()
        .map((m) => Map<String, dynamic>.from(m))
        .toList()
        : const [];
  }
}

final scannerBuilderApiProvider = Provider<ScannerBuilderApi>((ref) =>
    ScannerBuilderApi(
        ref.watch(apiClientProvider), ref.watch(authRepositoryProvider)));

final scannerPresetsProvider = FutureProvider.autoDispose(
        (ref) => ref.watch(scannerBuilderApiProvider).presets());

final scannerFieldsProvider = FutureProvider.autoDispose(
        (ref) => ref.watch(scannerBuilderApiProvider).fields());