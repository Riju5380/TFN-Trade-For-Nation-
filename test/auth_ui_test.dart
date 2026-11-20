import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tfn/app.dart';
import 'package:tfn/core/otp/otp_provider_exception.dart';
import 'helpers/fake_auth.dart';
import 'helpers/fake_community_chat.dart';
import 'helpers/fake_live_calls.dart';

/// Matches Home's time-of-day-dependent greeting, used here just to confirm
/// the app landed on Home after a successful login/signup. The name comes
/// from the logged-in fake user — see helpers/fake_auth.dart.
final _homeGreeting = find.textContaining(
    RegExp(r'^Good (morning|afternoon|evening|night), Priya Singh 👋🏻$'));

/// The redesigned auth forms are taller than the default 800x600 test screen,
/// so a button near the bottom would sit off-screen and ignore the test's tap.
/// Real phones scroll or are taller; this just gives the test a phone-like
/// tall virtual screen and restores the default afterwards.
void useTallScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 1800);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}
void main() {
  testWidgets(
      'Unauthenticated app launch lands on Login, and requires Terms acceptance to submit',
      (WidgetTester tester) async {
    useTallScreen(tester);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...loggedOutAuthOverrides(),
          ...liveCallsOverrides(),
          ...communityChatOverrides(),
        ],
        child: const TfnApp(),
      ),
    );
    await tester.pumpAndSettle();

    // With no persisted session, the router's redirect sends the app
    // straight to /login — no more Phase 1 Profile-screen shortcut.
    expect(find.text('Welcome Back'), findsOneWidget);

    final textFields = find.byType(TextField);
    await tester.enterText(textFields.at(0), 'raj@example.com');
    await tester.enterText(textFields.at(1), 'Password123!');

    // Login is gated on the Terms & Conditions checkbox (client-side only —
    // /login has no such field).
    await tester.tap(find.widgetWithText(ElevatedButton, 'Log In'));
    await tester.pumpAndSettle();
    expect(find.text('You must accept the Terms & Conditions to continue'),
        findsOneWidget);

    await tester.tap(find.byType(Checkbox).at(1));
    await tester.tap(find.widgetWithText(ElevatedButton, 'Log In'));
    await tester.pumpAndSettle();

    expect(_homeGreeting, findsOneWidget);
  });

  testWidgets('Forgot password -> OTP -> Reset password flow returns to Login',
      (WidgetTester tester) async {
    useTallScreen(tester);
    await tester.pumpWidget(
      ProviderScope(
        overrides: loggedOutAuthOverrides(),
        child: const TfnApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Welcome Back'), findsOneWidget);

    // 1. Open Forgot Password from Login
    await tester.tap(find.text('Forgot password?'));
    await tester.pumpAndSettle();
    expect(find.text('Reset your Password'), findsOneWidget);

    // 2. Submit Forgot Password request -> calls POST /forgot-password/otp
    //    (faked) -> navigates to OTP screen with OtpPurpose.passwordReset
    await tester.enterText(find.byType(TextField).first, 'raj@example.com');
    await tester.tap(find.text('Send Reset Request'));
    await tester.pumpAndSettle();
    expect(find.text('Enter Verification Code'), findsOneWidget);

    // 3. Enter a code and Verify -> there's no separate verify-code
    //    endpoint for password reset, so this just forwards to Reset Password.
    final otpBoxes = find.byType(TextField);
    for (var i = 0; i < 6; i++) {
      await tester.enterText(otpBoxes.at(i), '${i + 1}');
    }
    await tester.tap(find.widgetWithText(ElevatedButton, 'Verify OTP'));
    await tester.pumpAndSettle();
    expect(find.text('Create New Password'), findsOneWidget);

    // 4. Empty password validation
    await tester.tap(find.widgetWithText(ElevatedButton, 'Reset Password'));
    await tester.pumpAndSettle();
    expect(find.text('Password cannot be empty'), findsOneWidget);

    // 5. Mismatched password validation
    await tester.enterText(find.byType(TextField).first, 'Password123');
    await tester.enterText(find.byType(TextField).last, 'Password321');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Reset Password'));
    await tester.pumpAndSettle();
    expect(find.text('Passwords do not match'), findsOneWidget);

    // 6. Matching passwords -> calls POST /forgot-password/reset (faked,
    //    succeeds) -> back to Login with a confirmation SnackBar. Per the
    //    API doc, the user is NOT auto-logged-in after a reset.
    await tester.enterText(find.byType(TextField).last, 'Password123');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Reset Password'));
    await tester.pumpAndSettle();

    expect(find.text('Welcome Back'), findsOneWidget);
    expect(
        find.text('Password reset successful. Please log in.'), findsOneWidget);
  });

  testWidgets('Signup -> OTP verify logs the user in and lands on Home',
      (WidgetTester tester) async {
    useTallScreen(tester);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...loggedOutAuthOverrides(),
          ...liveCallsOverrides(),
          ...communityChatOverrides(),
        ],
        child: const TfnApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Sign up'));
    await tester.pumpAndSettle();
    expect(find.text('Create your TFN Account'), findsOneWidget);

    // Fields in build order: phone, email, full name, username, password,
    // confirm password.
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), '9876543210');
    await tester.enterText(fields.at(1), 'raj@example.com');
    await tester.enterText(fields.at(2), 'Raj Patel');
    await tester.enterText(
        fields.at(3), 'raj_patel'); // doesn't contain "taken" -> available
    await tester.enterText(fields.at(4), 'Password123!');
    await tester.enterText(fields.at(5), 'Password123!');
    await tester.ensureVisible(find.byType(Checkbox));
    await tester.tap(find.byType(Checkbox));

    // POST /register (faked, succeeds) -> navigates to OTP screen for signup.
    final signUpButton = find.widgetWithText(ElevatedButton, 'Sign Up');
    await tester.ensureVisible(signUpButton);
    await tester.tap(signUpButton);
    await tester.pumpAndSettle();
    expect(find.text('Enter Verification Code'), findsOneWidget);
    expect(
        find.text('We sent a 6-digit code to your registered mobile number.'),
        findsOneWidget);

    // POST /register/verify-otp (faked, succeeds) -> this logs the user in
    // for real, so the router sends the app straight to Home.
    final otpBoxes = find.byType(TextField);
    for (var i = 0; i < 6; i++) {
      await tester.enterText(otpBoxes.at(i), '${i + 1}');
    }
    await tester.tap(find.widgetWithText(ElevatedButton, 'Verify OTP'));
    await tester.pumpAndSettle();

    expect(_homeGreeting, findsOneWidget);
  });

  testWidgets(
      'Signup sends a real OTP via the provider, and Resend retries the '
      'same request instead of re-registering',
      (WidgetTester tester) async {
    useTallScreen(tester);
    final otpProviderService = FakeOtpProviderService();
    await tester.pumpWidget(
      ProviderScope(
        overrides:
            loggedOutAuthOverrides(otpProviderService: otpProviderService),
        child: const TfnApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Sign up'));
    await tester.pumpAndSettle();

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), '9876543210');
    await tester.enterText(fields.at(1), 'raj@example.com');
    await tester.enterText(fields.at(2), 'Raj Patel');
    await tester.enterText(fields.at(3), 'raj_patel');
    await tester.enterText(fields.at(4), 'Password123!');
    await tester.enterText(fields.at(5), 'Password123!');
    await tester.ensureVisible(find.byType(Checkbox));
    await tester.tap(find.byType(Checkbox));

    final signUpButton = find.widgetWithText(ElevatedButton, 'Sign Up');
    await tester.ensureVisible(signUpButton);
    await tester.tap(signUpButton);
    await tester.pumpAndSettle();
    expect(find.text('Enter Verification Code'), findsOneWidget);

    // POST /register succeeded, then the app sent a real OTP via the
    // provider (not the backend's dead stub) to the full E.164 number.
    expect(otpProviderService.lastSentIdentifier, '+919876543210');

    // Advance past the 30s countdown, then Resend — this must call the
    // provider's retryOtp for the same reqId, never POST /register again.
    await tester.pump(const Duration(seconds: 31));
    await tester.tap(find.text('Resend OTP'));
    await tester.pumpAndSettle();

    expect(otpProviderService.retryCount, 1);
    expect(find.text('A new OTP code has been sent.'), findsOneWidget);
  });

  testWidgets(
      'Forgot password by email never touches the MSG91 provider — plain '
      'code submitted directly to the backend',
      (WidgetTester tester) async {
    useTallScreen(tester);
    final otpProviderService = FakeOtpProviderService();
    await tester.pumpWidget(
      ProviderScope(
        overrides:
            loggedOutAuthOverrides(otpProviderService: otpProviderService),
        child: const TfnApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Forgot password?'));
    await tester.pumpAndSettle();

    // Email is the default Reset Method — no need to switch segments.
    await tester.enterText(find.byType(TextField).first, 'raj@example.com');
    await tester.tap(find.text('Send Reset Request'));
    await tester.pumpAndSettle();
    expect(find.text('Enter Verification Code'), findsOneWidget);

    // The MSG91 provider was never called for an email identifier.
    expect(otpProviderService.lastSentIdentifier, isNull);

    final otpBoxes = find.byType(TextField);
    for (var i = 0; i < 6; i++) {
      await tester.enterText(otpBoxes.at(i), '${i + 1}');
    }
    await tester.tap(find.widgetWithText(ElevatedButton, 'Verify OTP'));
    await tester.pumpAndSettle();

    // Verify never called the provider either — the typed code went
    // straight through to Reset Password unchecked.
    expect(otpProviderService.lastVerifiedOtp, isNull);
    expect(find.text('Create New Password'), findsOneWidget);
  });

  testWidgets('OTP screen shows the provider\'s error when the code is wrong',
      (WidgetTester tester) async {
    useTallScreen(tester);
    final otpProviderService = FakeOtpProviderService()
      ..verifyOtpError =
          const OtpProviderException('That code is incorrect or has expired.');
    await tester.pumpWidget(
      ProviderScope(
        overrides:
            loggedOutAuthOverrides(otpProviderService: otpProviderService),
        child: const TfnApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Sign up'));
    await tester.pumpAndSettle();

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), '9876543210');
    await tester.enterText(fields.at(1), 'raj@example.com');
    await tester.enterText(fields.at(2), 'Raj Patel');
    await tester.enterText(fields.at(3), 'raj_patel');
    await tester.enterText(fields.at(4), 'Password123!');
    await tester.enterText(fields.at(5), 'Password123!');
    await tester.ensureVisible(find.byType(Checkbox));
    await tester.tap(find.byType(Checkbox));

    final signUpButton = find.widgetWithText(ElevatedButton, 'Sign Up');
    await tester.ensureVisible(signUpButton);
    await tester.tap(signUpButton);
    await tester.pumpAndSettle();

    final otpBoxes = find.byType(TextField);
    for (var i = 0; i < 6; i++) {
      await tester.enterText(otpBoxes.at(i), '${i + 1}');
    }
    await tester.tap(find.widgetWithText(ElevatedButton, 'Verify OTP'));
    await tester.pumpAndSettle();

    expect(find.text('That code is incorrect or has expired.'),
        findsOneWidget);
    // Still on the OTP screen — verification never reached the backend.
    expect(find.text('Enter Verification Code'), findsOneWidget);
  });
}
