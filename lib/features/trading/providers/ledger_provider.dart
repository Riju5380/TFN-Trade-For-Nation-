import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/wallet_transaction_model.dart';
import '../repository/paper_trading_repository.dart';
import 'paged_list_notifier.dart';

/// The cash ledger (`GET /wallet/transactions`), newest first.
///
/// Cash only: money blocked for pending orders or margin never appears here
/// (PHASE_2 §6.9). Same paging, refresh and error handling as the order book.
final ledgerProvider = StateNotifierProvider.autoDispose<
    PagedListNotifier<WalletTransaction>, PagedState<WalletTransaction>>(
  (ref) => PagedListNotifier<WalletTransaction>(
    ref,
    (token, page) => ref
        .read(paperTradingRepositoryProvider)
        .fetchLedger(token: token, page: page),
  ),
);
