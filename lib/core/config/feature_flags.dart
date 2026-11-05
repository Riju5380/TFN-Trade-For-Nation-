/// Compile-time feature flags for TFN.
///
/// Flags are `const` (not Riverpod providers) on purpose: they are decided
/// per release build, never at runtime, and a `const false` lets the Dart
/// compiler tree-shake the code it guards out of the shipped app.
library;

/// Whether the Paper Trading feature (Market tab, Wallet, Orders, Portfolio,
/// and every entry point into them) is part of this build.
///
/// v1 ships as a trading-learning + community app, so this is `false`.
/// Flip it to `true` when Paper Trading launches — the code under
/// `lib/features/trading/` and `lib/features/wallet/` is kept intact for
/// exactly that. Gated places: the router, [BottomNavBar], `kTopBarConfigs`,
/// the Home screen, and Community Chat's access-denied view.
const bool kPaperTradingEnabled = false;
