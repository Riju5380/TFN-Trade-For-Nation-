import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../models/segment_status_model.dart';

/// Data access for the Market's segment list
/// (docs/paper-trading/PHASE_1_Foundation.md §3).
///
/// An interface so widget tests can swap in a fake instead of the network.
abstract class SegmentsRepository {
  /// `GET /paper-trading/segments` — which segments are enabled, open or
  /// closed, and whether prices are live. Needs a login but NOT an active
  /// wallet, so it works before the user subscribes.
  Future<SegmentsInfo> fetchSegments({required String token});
}

/// Real [SegmentsRepository] talking to the Laravel backend.
class ApiSegmentsRepository implements SegmentsRepository {
  final ApiClient _client;

  /// Constructs the repository around a shared [ApiClient].
  ApiSegmentsRepository(this._client);

  @override
  Future<SegmentsInfo> fetchSegments({required String token}) async {
    final json = await _client.get('/paper-trading/segments', token: token);
    return SegmentsInfo.fromJson(json);
  }
}

/// Provider exposing the [SegmentsRepository]. Overridden in widget tests.
final segmentsRepositoryProvider = Provider<SegmentsRepository>(
  (ref) => ApiSegmentsRepository(ref.watch(apiClientProvider)),
);
