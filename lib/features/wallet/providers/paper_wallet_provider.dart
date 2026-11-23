import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/payments/razorpay_checkout_service.dart';
import '../../auth/providers/auth_provider.dart';
import '../../trading/models/wallet_balances_model.dart';
import '../../trading/providers/paper_trading_refresh_provider.dart';
import '../models/paper_wallet_model.dart';
import '../models/subscription_order_model.dart';
import '../repository/paper_wallet_repository.dart';

/// Everything the Paper Trading gate and subscribe screen need to draw.
class PaperWalletState {
  /// The last wallet fetched from the server, or `null` before the first
  /// successful load.
  final PaperWallet? wallet;

  /// True while the wallet is being fetched.
  final bool isLoading;

  /// Message from the last failed wallet fetch, or `null`.
  final String? loadError;

  /// True while a subscribe → pay → verify flow is in flight.
  final bool isSubscribing;

  /// Message from the last failed subscribe/verify, or `null`. Never set for
  /// a user simply closing the payment sheet.
  final String? subscribeError;

  /// True when the user HAS paid but the verify call could not reach the
  /// server. The screen then offers "Retry" which re-sends **verify only** —
  /// never a second subscribe, which would charge them twice (Phase 1 §6.2).
  final bool hasPendingVerification;

  /// Constructs a [PaperWalletState].
  const PaperWalletState({
    this.wallet,
    this.isLoading = false,
    this.loadError,
    this.isSubscribing = false,
    this.subscribeError,
    this.hasPendingVerification = false,
  });

  /// Returns a copy with the given fields replaced. The `clear*` flags exist
  /// because passing `null` to a nullable `copyWith` argument means "keep the
  /// old value", so wiping an error needs its own switch.
  PaperWalletState copyWith({
    PaperWallet? wallet,
    bool? isLoading,
    String? loadError,
    bool clearLoadError = false,
    bool? isSubscribing,
    String? subscribeError,
    bool clearSubscribeError = false,
    bool? hasPendingVerification,
  }) {
    return PaperWalletState(
      wallet: wallet ?? this.wallet,
      isLoading: isLoading ?? this.isLoading,
      loadError: clearLoadError ? null : (loadError ?? this.loadError),
      isSubscribing: isSubscribing ?? this.isSubscribing,
      subscribeError:
          clearSubscribeError ? null : (subscribeError ?? this.subscribeError),
      hasPendingVerification:
          hasPendingVerification ?? this.hasPendingVerification,
    );
  }
}

/// Loads the user's Paper Trading wallet and runs the subscription payment.
///
/// Mirrors the course-purchase flow (`CourseDetailNotifier.purchase`): create
/// a Razorpay order on the backend, open Checkout, then verify the payment.
///
/// It also listens to the app lifecycle ([WidgetsBindingObserver]): whenever
/// the app returns to the foreground it re-reads the wallet. WHY: an admin can
/// grant Paper Trading access with no payment in the app, and access must be
/// decided from `is_active` alone — so a user who was granted access while the
/// app sat in the background gets in as soon as they reopen it.
class PaperWalletNotifier extends StateNotifier<PaperWalletState>
    with WidgetsBindingObserver {
  final PaperWalletRepository _repository;
  final Ref _ref;

  /// A paid-but-unverified payment kept so [subscribe] can retry verify only.
  _PendingVerification? _pending;

  /// Constructs the notifier. The provider below calls [load] right after.
  PaperWalletNotifier(this._repository, this._ref)
      : super(const PaperWalletState()) {
    // ensureInitialized is a no-op in the running app and keeps plain unit
    // tests (no widget binding yet) from crashing.
    WidgetsFlutterBinding.ensureInitialized().addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState lifecycle) {
    if (lifecycle == AppLifecycleState.resumed) {
      load(silent: true);
      // Orders may have filled while the app was in the background: any open
      // list (orders, positions, trades, ledger) reloads in place too.
      requestPaperTradingRefresh(_ref);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Replaces the cash figures of the loaded wallet with the `wallet` block
  /// from an order, cancel or square-off response (or an `order.updated`
  /// event), so the Market header updates instantly. Does nothing before the
  /// first load.
  void applyBalances(WalletBalances balances) {
    final current = state.wallet;
    if (current == null) return;
    state = state.copyWith(wallet: current.withBalances(balances));
  }

  /// Fetches `GET /paper-trading/wallet` and stores the result.
  ///
  /// Called when the Market tab opens, after a successful payment, and when
  /// the app is resumed. A 401 logs the user out (their token is dead); any
  /// other failure becomes [PaperWalletState.loadError] so the gate can show
  /// a Retry button.
  ///
  /// With [silent] true (the resume refresh) an already-loaded wallet stays on
  /// screen: no spinner, and a failed refresh is ignored rather than replacing
  /// a working screen with an error.
  Future<void> load({bool silent = false}) async {
    final token = _ref.read(authProvider).token;
    if (token == null) return;

    final quiet = silent && state.wallet != null;
    if (!quiet) {
      state = state.copyWith(isLoading: true, clearLoadError: true);
    }
    try {
      final wallet = await _repository.fetchWallet(token: token);
      if (!mounted) return;
      state = state.copyWith(wallet: wallet, isLoading: false);
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.statusCode == 401) {
        await _ref.read(authProvider.notifier).logout();
        return;
      }
      if (quiet) return;
      state = state.copyWith(isLoading: false, loadError: e.message);
    } catch (_) {
      if (quiet) return;
      // Not an API error — the request never reached the server (offline,
      // timeout, bad response). Same Retry UI, friendlier wording.
      if (!mounted) return;
      state = state.copyWith(
        isLoading: false,
        loadError: 'Could not reach the server. Check your connection.',
      );
    }
  }

  /// Runs the whole subscription: create order → Razorpay Checkout → verify.
  ///
  /// If an earlier attempt already paid but verify failed to reach the
  /// server, this re-sends **only verify** (see
  /// [PaperWalletState.hasPendingVerification]).
  Future<void> subscribe() async {
    final token = _ref.read(authProvider).token;
    if (token == null || state.isSubscribing) return;

    state = state.copyWith(isSubscribing: true, clearSubscribeError: true);

    final pending = _pending;
    if (pending != null) {
      await _verify(pending, token);
      return;
    }

    try {
      final order = await _repository.subscribe(token: token);
      final result = await _ref.read(razorpayCheckoutServiceProvider).checkout(
            keyId: order.key,
            orderId: order.orderId,
            amountInPaise: order.amountInPaise,
            currency: order.currency,
            name: 'TFN Paper Trading',
            description: 'Paper Trading subscription',
          );
      if (!mounted) return;

      if (result.cancelled) {
        // Closing the payment sheet is not an error — stay quiet.
        state = state.copyWith(isSubscribing: false);
        return;
      }
      if (!result.success) {
        state = state.copyWith(
          isSubscribing: false,
          subscribeError: result.errorMessage ?? 'Payment failed.',
        );
        return;
      }
      await _verify(_PendingVerification(order, result), token);
    } on ApiException catch (e) {
      await _handleApiError(e, notConfiguredIsFriendly: true);
    } catch (_) {
      if (!mounted) return;
      state = state.copyWith(
        isSubscribing: false,
        subscribeError: 'Could not reach the server. Check your connection.',
      );
    }
  }

  /// Sends the verify call for a completed payment and, on success, stores the
  /// credited wallet.
  ///
  /// A network failure here is the dangerous case: the money has left the
  /// user's account but we do not know the wallet was credited. So we KEEP the
  /// payment in [_pending] and let the user retry verify — never subscribe
  /// again.
  Future<void> _verify(_PendingVerification pending, String token) async {
    try {
      final wallet = await _repository.verifySubscription(
        pending.order.paymentId,
        razorpayOrderId: pending.result.orderId!,
        razorpayPaymentId: pending.result.paymentId!,
        razorpaySignature: pending.result.signature!,
        token: token,
      );
      _pending = null;
      if (!mounted) return;
      state = state.copyWith(
        wallet: wallet,
        isSubscribing: false,
        hasPendingVerification: false,
      );
    } on ApiException catch (e) {
      // The server answered, so this is a definite "no" (e.g. 422 signature
      // check failed) — retrying the same payload will not help.
      _pending = null;
      await _handleApiError(e);
    } catch (_) {
      _pending = pending;
      if (!mounted) return;
      state = state.copyWith(
        isSubscribing: false,
        hasPendingVerification: true,
        subscribeError:
            'We could not confirm your payment. Tap Retry — you will not be '
            'charged again.',
      );
    }
  }

  /// Turns an [ApiException] from the subscribe/verify calls into state.
  ///
  /// 401 logs out. A 404 on subscribe means the admin has not configured a
  /// plan yet, which gets a friendly "not available yet" message.
  Future<void> _handleApiError(
    ApiException e, {
    bool notConfiguredIsFriendly = false,
  }) async {
    if (!mounted) return;
    if (e.statusCode == 401) {
      await _ref.read(authProvider.notifier).logout();
      return;
    }
    final message = notConfiguredIsFriendly && e.statusCode == 404
        ? 'Paper Trading is not available yet. Please try again later.'
        : e.message;
    state = state.copyWith(
      isSubscribing: false,
      hasPendingVerification: false,
      subscribeError: message,
    );
  }
}

/// A payment the user completed in Razorpay whose verify call has not been
/// confirmed by the server yet.
class _PendingVerification {
  final SubscriptionOrder order;
  final RazorpayCheckoutResult result;

  const _PendingVerification(this.order, this.result);
}

/// Provider exposing the Paper Trading wallet state.
///
/// Watches the auth token so logging out and in as someone else builds a fresh
/// notifier (and never shows the previous user's wallet), then loads the
/// wallet straight away.
final paperWalletProvider =
    StateNotifierProvider<PaperWalletNotifier, PaperWalletState>((ref) {
  ref.watch(authProvider.select((auth) => auth.token));
  final notifier = PaperWalletNotifier(
    ref.watch(paperWalletRepositoryProvider),
    ref,
  );
  notifier.load();
  return notifier;
});
