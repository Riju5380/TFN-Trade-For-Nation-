import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tfn/app.dart';
import 'package:tfn/core/storage/study_storage.dart';
import 'package:tfn/features/auth/providers/auth_provider.dart';
import 'package:tfn/features/profile/screens/change_password_screen.dart';
import 'package:tfn/features/profile/screens/profile_screen.dart';
import 'helpers/fake_auth.dart';
import 'helpers/fake_community_chat.dart';
import 'helpers/fake_courses.dart';
import 'helpers/fake_live_calls.dart';
import 'helpers/fake_news.dart';
import 'helpers/fake_study_storage.dart';

/// Opens the app signed in, then the Profile page via the top-bar avatar.
Future<void> _openProfile(WidgetTester tester) async {
  tester.view.physicalSize = const Size(800, 3200);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...loggedInAuthOverrides(),
        ...communityChatOverrides(),
        ...newsOverrides(repository: FakeNewsRepository()),
        ...coursesOverrides(repository: FakeCourseRepository()),
        ...liveCallsOverrides(),
        studyStorageProvider.overrideWithValue(FakeStudyStorage()),
      ],
      child: const TfnApp(),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.byTooltip('Profile'));
  await tester.pumpAndSettle();
}

void main() {
  group('maskPhone', () {
    test('keeps the country code and the last three digits', () {
      expect(maskPhone('+919876543210'), '+91 ••••• ••210');
    });

    test('leaves a very short value alone', () {
      expect(maskPhone('123'), '123');
    });
  });

  testWidgets('Profile shows who you are, the account details and the rows',
      (tester) async {
    await _openProfile(tester);

    expect(find.byType(ProfileScreen), findsOneWidget);
    expect(find.text('Priya Singh'), findsOneWidget);
    expect(find.text('@priya_singh'), findsWidgets);
    expect(find.text('Phone verified'), findsOneWidget);
    expect(find.text('priya@example.com'), findsOneWidget);
    expect(find.text('+919876543210'), findsOneWidget);

    for (final label in [
      'My notes',
      'Certifications',
      'Live calls',
      'Password',
      'Contact support',
      'Terms & Conditions',
      'Privacy policy',
      'Log out',
    ]) {
      expect(find.text(label), findsOneWidget, reason: label);
    }
  });

  testWidgets('the Password row opens Change password with a masked number',
      (tester) async {
    await _openProfile(tester);
    await tester.tap(find.text('Password'));
    await tester.pumpAndSettle();

    expect(find.byType(ChangePasswordScreen), findsOneWidget);
    expect(find.text('+91 ••••• ••210'), findsOneWidget);
    expect(find.text('Send code'), findsOneWidget);
  });

  testWidgets('Terms from Profile are read-only; Privacy policy opens',
      (tester) async {
    await _openProfile(tester);

    await tester.tap(find.text('Terms & Conditions'));
    await tester.pumpAndSettle();
    expect(find.text('1. About TFN'), findsOneWidget);
    expect(find.text('I Agree'), findsNothing);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Privacy policy'));
    await tester.pumpAndSettle();
    expect(find.text('1. What we collect'), findsOneWidget);
  });

  testWidgets('Log out asks first; Cancel keeps you signed in', (tester) async {
    await _openProfile(tester);
    final container =
        ProviderScope.containerOf(tester.element(find.byType(ProfileScreen)));

    await tester.ensureVisible(find.text('Log out'));
    await tester.tap(find.text('Log out'));
    await tester.pumpAndSettle();
    expect(find.text('Log out?'), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(container.read(authProvider).status, AuthStatus.authenticated);

    await tester.tap(find.text('Log out'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Log out'));
    await tester.pumpAndSettle();
    expect(container.read(authProvider).status, AuthStatus.unauthenticated);
  });
}
