# TFN — Coding Conventions

## Why Riverpod (for context)
- Compile-time safe — mistakes get caught before running the app.
- No `BuildContext` needed to read state — fewer beginner bugs.
- Scales cleanly across many independent features (auth, wallet, courses, news)
  without deeply nested widgets, which is exactly what TFN needs.

## File naming
- All lowercase, words separated by underscores: `login_screen.dart`, `watchlist_provider.dart`
- Screens end in `_screen.dart`
- Riverpod providers end in `_provider.dart`
- Data models end in `_model.dart` (e.g., `stock_model.dart`)
- Repositories end in `_repository.dart`

## Class naming
- PascalCase: `LoginScreen`, `WatchlistProvider`, `StockModel`
- Widgets that are reusable across features go in `core/widgets/` and are
  prefixed `App` (e.g., `AppButton`, `AppLoader`) so it's obvious they're shared.

## Comments — REQUIRED for learning
Every function, widget, and Riverpod provider must have a `///` doc comment:

```dart
/// Builds the login form.
///
/// Shows email/phone + password fields based on [loginMethod].
/// Calls [onSubmit] when the user taps the login button.
Widget buildLoginForm(LoginMethod loginMethod, VoidCallback onSubmit) {
  // ...
}
```

For trickier logic (e.g. P&L calculation, OTP validation), add an inline
comment explaining the *reasoning*, not just what the line does:

```dart
// We check length == 4 here because OTP is currently mocked as "1111".
// This will be replaced by real OTP verification against the backend in Phase 2.
if (otp == '1111') {
  // ...
}
```

## State management rules (Riverpod)
- One provider file per logical piece of state (e.g., `auth_provider.dart`,
  `watchlist_provider.dart`) — don't cram unrelated state into one provider.
- Prefer `StateNotifierProvider` or `NotifierProvider` for state that changes
  over time (auth status, wallet balance, watchlist list).
- Prefer plain `Provider` for read-only/derived values (e.g., "total portfolio
  value" derived from holdings + prices).
- Screens should only ever **watch** providers, never hold their own
  `setState` for data that belongs to a feature.

## Mock data rule (Phase 1)
- All dummy data lives in `lib/mock_data/`.
- Repository classes return mock data in Phase 1, so screens are built the
  same way they'll work later.
- When a phase's real logic is implemented, delete the corresponding mock
  data usage in that repository — do NOT leave dummy fallbacks in production
  code.

## Formatting
- Run `flutter analyze` and `dart format .` before committing.
- Keep widgets small — if a `build()` method is over ~40 lines, extract a
  private widget or a separate file.
