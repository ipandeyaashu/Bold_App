import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../model/calls/call_models.dart';
import '../../../repository/calls/instrument_repository.dart';

/// Live lookup for `GET /api/v1/instruments/{instrument_id}`.
final instrumentDetailProvider =
    FutureProvider.autoDispose.family<InstrumentDetailModel, String>(
  (ref, instrumentId) =>
      ref.watch(instrumentRepositoryProvider).getInstrument(instrumentId),
);
