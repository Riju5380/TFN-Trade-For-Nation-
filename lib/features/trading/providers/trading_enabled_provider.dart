import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Whether the Buy / Sell buttons are allowed to open the order sheet.
///
/// WHY a switch: the backend ships paper trading in phases
/// (docs/paper-trading/README.md). In Phase 1 there are no orders yet, so the
/// buttons stay visible but disabled with "Trading opens soon"
/// (PHASE_1_Foundation.md §6.6 and §8). When Phase 2 (order engine) is live
/// this single value becomes `true` — no screen needs editing.
///
/// A plain [StateProvider] is enough: it is one boolean, and tests flip it
/// with `overrideWith` to exercise the order sheet.
final tradingEnabledProvider = StateProvider<bool>((ref) => false);
