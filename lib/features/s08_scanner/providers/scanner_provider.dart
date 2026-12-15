import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../model/calls/call_models.dart';
import '../../../model/scanner/scanner_models.dart';
import '../../../repository/scanner/scanner_repository.dart';

/// Manages S08 scanners backed by the live `/api/v1/scanners` endpoints.
class ScannerListNotifier extends AsyncNotifier<List<ScannerModel>> {
  @override
  Future<List<ScannerModel>> build() async {
    final page = await ref.watch(scannerRepositoryProvider).listScanners();
    return page.data;
  }

  Future<void> refresh({int pageSize = 50}) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final page = await ref
          .read(scannerRepositoryProvider)
          .listScanners(pageSize: pageSize);
      return page.data;
    });
  }

  Future<ScannerModel> create({
    required String name,
    String? description,
    required ScannerCriteria criteria,
  }) async {
    final created = await ref.read(scannerRepositoryProvider).createScanner(
          name: name,
          description: description,
          criteria: criteria,
        );
    final current = state.value ?? const <ScannerModel>[];
    state = AsyncData([created, ...current]);
    return created;
  }

  Future<ScannerModel> updateScanner(
    String id, {
    String? name,
    String? description,
    ScannerCriteria? criteria,
    bool? isActive,
  }) async {
    final updated = await ref.read(scannerRepositoryProvider).updateScanner(
          id,
          name: name,
          description: description,
          criteria: criteria,
          isActive: isActive,
        );
    final current = state.value ?? const <ScannerModel>[];
    state = AsyncData([
      for (final s in current)
        if (s.id == id) updated else s,
    ]);
    return updated;
  }

  Future<ScannerModel> toggleActive(ScannerModel scanner) =>
      updateScanner(scanner.id, isActive: !scanner.isActive);

  Future<void> delete(String id) async {
    await ref.read(scannerRepositoryProvider).deleteScanner(id);
    final current = state.value ?? const <ScannerModel>[];
    state = AsyncData([for (final s in current) if (s.id != id) s]);
  }
}

final scannerListProvider =
    AsyncNotifierProvider<ScannerListNotifier, List<ScannerModel>>(
  ScannerListNotifier.new,
);

/// `GET /api/v1/scanners/{scanner_id}/runs`
final scannerRunsListProvider =
    FutureProvider.autoDispose.family<List<ScannerRunModel>, String>(
  (ref, scannerId) =>
      ref.watch(scannerRepositoryProvider).listRuns(scannerId),
);

/// `GET /api/v1/scanners/{scanner_id}/calls`
final scannerCallsProvider =
    FutureProvider.autoDispose.family<List<CallModel>, String>(
  (ref, scannerId) async {
    final page = await ref
        .watch(scannerRepositoryProvider)
        .listCalls(scannerId, pageSize: 200);
    return page.data;
  },
);
