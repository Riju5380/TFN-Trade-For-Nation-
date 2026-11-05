import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tfn/features/auth/widgets/password_strength_meter.dart';

void main() {
  test('score counts length, mixed case, digit and symbol', () {
    expect(PasswordStrengthMeter.score(''), 0);
    expect(PasswordStrengthMeter.score('abc'), 0);
    expect(PasswordStrengthMeter.score('abcdefgh'), 1); // length only
    expect(PasswordStrengthMeter.score('Abcdefgh'), 2); // + mixed case
    expect(PasswordStrengthMeter.score('Abcdefg1'), 3); // + digit
    expect(PasswordStrengthMeter.score('Abcdef1!'), 4); // + symbol
  });

  testWidgets('shows nothing when empty, and the label once typing starts',
      (tester) async {
    Widget host(String password) => MaterialApp(
          home: Scaffold(body: PasswordStrengthMeter(password: password)),
        );

    await tester.pumpWidget(host(''));
    expect(find.textContaining('Strength'), findsNothing);

    await tester.pumpWidget(host('Greeks#2026'));
    expect(find.textContaining('Strength'), findsOneWidget);
    expect(find.textContaining('Strong', findRichText: true), findsOneWidget);
  });
}
