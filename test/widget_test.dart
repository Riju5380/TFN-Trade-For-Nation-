import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tfn/app.dart';
import 'helpers/fake_auth.dart';

void main() {
  testWidgets('App initialization test', (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: loggedInAuthOverrides(),
        child: const TfnApp(),
      ),
    );
    expect(find.byType(TfnApp), findsOneWidget);
  });
}
