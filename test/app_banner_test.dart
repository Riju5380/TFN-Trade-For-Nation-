import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tfn/core/theme/app_theme.dart';
import 'package:tfn/core/widgets/app_banner.dart';

Widget _host(Widget child) => MaterialApp(
      theme: AppTheme.dark,
      home: Scaffold(body: SizedBox(width: 350, height: 150, child: child)),
    );

void main() {
  testWidgets('no image address shows the default TFN banner', (tester) async {
    await tester.pumpWidget(_host(const AppBannerImage(imageUrl: null)));
    expect(find.byType(AppDefaultBanner), findsOneWidget);
    expect(find.byType(Image), findsOneWidget); // the logo
  });

  testWidgets('an empty address also falls back to the default banner',
      (tester) async {
    await tester.pumpWidget(_host(const AppBannerImage(imageUrl: '')));
    expect(find.byType(AppDefaultBanner), findsOneWidget);
  });

  testWidgets('the default banner fits a card-sized and a tiny area',
      (tester) async {
    await tester.pumpWidget(_host(const AppDefaultBanner()));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light,
      home: const Scaffold(
        body: SizedBox(width: 60, height: 40, child: AppDefaultBanner()),
      ),
    ));
    expect(tester.takeException(), isNull);
  });
}
