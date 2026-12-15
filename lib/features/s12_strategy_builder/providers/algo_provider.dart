import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../model/algo/algo_models.dart';
import '../../../model/calls/call_models.dart';
import '../../../repository/algo/algo_repository.dart';

/// Manages S12 algos backed by the live `/api/v1/algos` endpoints.
class AlgoListNotifier extends AsyncNotifier<List<AlgoModel>> {
  int _currentPage = 1;
  int _pageSize = 50;
  int _total = 0;

  int get currentPage => _currentPage;
  int get pageSize => _pageSize;
  int get total => _total;
  bool get hasNextPage => _currentPage * _pageSize < _total;

  @override
  Future<List<AlgoModel>> build() async {
    final page = await ref
        .watch(algoRepositoryProvider)
        .listAlgos(page: _currentPage, pageSize: _pageSize);
    _total = page.total;
    return page.data;
  }

  Future<void> refresh({int? page, int? pageSize}) async {
    if (page != null) _currentPage = page;
    if (pageSize != null) _pageSize = pageSize;
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final result = await ref
          .read(algoRepositoryProvider)
          .listAlgos(page: _currentPage, pageSize: _pageSize);
      _total = result.total;
      return result.data;
    });
  }

  Future<AlgoModel> create({
    required String name,
    String? description,
    required String scannerId,
    required AlgoConfig config,
  }) async {
    final created = await ref.read(algoRepositoryProvider).createAlgo(
          name: name,
          description: description,
          scannerId: scannerId,
          config: config,
        );
    final current = state.value ?? const <AlgoModel>[];
    state = AsyncData([created, ...current]);
    return created;
  }

  Future<AlgoModel> updateAlgo(
    String id, {
    String? name,
    String? description,
    String? scannerId,
    AlgoConfig? config,
    bool? isActive,
  }) async {
    final updated = await ref.read(algoRepositoryProvider).updateAlgo(
          id,
          name: name,
          description: description,
          scannerId: scannerId,
          config: config,
          isActive: isActive,
        );
    _replace(id, updated);
    return updated;
  }

  Future<AlgoModel> activate(String id) async {
    final updated = await ref.read(algoRepositoryProvider).activateAlgo(id);
    _replace(id, updated);
    return updated;
  }

  Future<AlgoModel> pause(String id) async {
    final updated = await ref.read(algoRepositoryProvider).pauseAlgo(id);
    _replace(id, updated);
    return updated;
  }

  Future<void> delete(String id) async {
    await ref.read(algoRepositoryProvider).deleteAlgo(id);
    final current = state.value ?? const <AlgoModel>[];
    state = AsyncData([for (final a in current) if (a.id != id) a]);
  }

  void _replace(String id, AlgoModel updated) {
    final current = state.value ?? const <AlgoModel>[];
    state = AsyncData([
      for (final a in current)
        if (a.id == id) updated else a,
    ]);
  }
}

final algoListProvider =
    AsyncNotifierProvider<AlgoListNotifier, List<AlgoModel>>(
  AlgoListNotifier.new,
);

/// `GET /api/v1/algos/{algo_id}/runs`
final algoRunsListProvider =
    FutureProvider.autoDispose.family<List<AlgoRunModel>, String>(
  (ref, algoId) => ref.watch(algoRepositoryProvider).listRuns(algoId),
);

/// `GET /api/v1/algos/{algo_id}/calls`
final algoCallsProvider =
    FutureProvider.autoDispose.family<List<CallModel>, String>(
  (ref, algoId) async {
    final page = await ref
        .watch(algoRepositoryProvider)
        .listCalls(algoId, pageSize: 200);
    return page.data;
  },
);
