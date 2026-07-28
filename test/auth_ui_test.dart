import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tfn/app.dart';

/// Automated widget test for Phase 1 Authentication screens UI.
void main() {
  testWidgets('Auth screens rendering and navigation preview test',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: TfnApp(),
      ),
    );
    await tester.pumpAndSettle();

    // 1. Navigate to Profile screen via persistent top bar icon
    await tester.tap(find.byTooltip('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('🛠️ Phase 1 Auth Preview'), findsOneWidget);

    // 2. Open Login Screen from Profile screen preview section
    await tester.tap(find.text('Login'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome Back'), findsOneWidget);
    expect(find.text('Email Address'), findsOneWidget);

    // 3. Switch login method to Phone
    await tester.tap(find.text('Phone'));
    await tester.pumpAndSettle();
    expect(find.text('+91'), findsOneWidget);
    expect(find.text('Phone Number'), findsOneWidget);

    // 4. Open Forgot Password from Login
    await tester.tap(find.text('Forgot password?'));
    await tester.pumpAndSettle();
    expect(find.text('Reset your Password'), findsOneWidget);

    // 5. Submit Forgot Password request -> navigates to OTP screen with OtpPurpose.passwordReset
    await tester.tap(find.text('Send Reset Request'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Enter Verification Code'), findsOneWidget);

    // 6. Verify OTP for password reset -> navigates to ResetPasswordScreen
    await tester.tap(find.widgetWithText(ElevatedButton, 'Verify OTP'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Create New Password'), findsOneWidget);

    // 7. Test Empty Password Validation
    await tester.tap(find.widgetWithText(ElevatedButton, 'Reset Password'));
    await tester.pumpAndSettle();
    expect(find.text('Password cannot be empty'), findsOneWidget);

    // 8. Test Mismatched Password Validation
    await tester.enterText(find.byType(TextField).first, 'Password123');
    await tester.enterText(find.byType(TextField).last, 'Password321');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Reset Password'));
    await tester.pumpAndSettle();
    expect(find.text('Passwords do not match'), findsOneWidget);

    // 9. Enter Matching Passwords and Submit -> Navigates to Login with SnackBar
    await tester.enterText(find.byType(TextField).last, 'Password123');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Reset Password'));
    await tester.pumpAndSettle();

    expect(find.text('Welcome Back'), findsOneWidget);
    expect(find.text('Password reset successful. Please log in.'), findsOneWidget);
  });
}
