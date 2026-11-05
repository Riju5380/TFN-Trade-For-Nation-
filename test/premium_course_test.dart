import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tfn/core/theme/app_theme.dart';
import 'package:tfn/core/utils/rupee_format.dart';
import 'package:tfn/features/courses/models/course_model.dart';
import 'package:tfn/features/courses/widgets/course_card.dart';
import 'package:tfn/features/courses/widgets/premium_badge.dart';

Course _course(double price, {bool hasAccess = false}) => Course(
      id: 1,
      title: 'Masterclass',
      slug: 'masterclass',
      description: '',
      price: price,
      isFree: price == 0,
      instructorName: 'TFN',
      ratingCount: 0,
      studentCount: 0,
      hasAccess: hasAccess,
      createdAt: DateTime(2026, 1, 1),
    );

Widget _card(Course course) => MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(
        // Scrollable like the real course list (a full-width card is taller
        // than the 600px test window).
        body: SingleChildScrollView(
          child: CourseCard(course: course, onTap: () {}),
        ),
      ),
    );

void main() {
  group('Course.isPremium', () {
    test('only courses priced ABOVE 10,000 are premium', () {
      expect(_course(0).isPremium, isFalse);
      expect(_course(9999).isPremium, isFalse);
      expect(_course(10000).isPremium,
          isFalse); // exactly 10,000 is not "more than"
      expect(_course(10001).isPremium, isTrue);
      expect(_course(50000).isPremium, isTrue);
    });
  });

  group('formatRupees', () {
    test('uses Indian digit grouping', () {
      expect(formatRupees(0), '₹0');
      expect(formatRupees(999), '₹999');
      expect(formatRupees(1000), '₹1,000');
      expect(formatRupees(50000), '₹50,000');
      expect(formatRupees(125000), '₹1,25,000');
      expect(formatRupees(12345678), '₹1,23,45,678');
    });

    test('rounds to whole rupees', () {
      expect(formatRupees(1499.6), '₹1,500');
    });
  });

  group('CourseCard', () {
    testWidgets('a premium course shows the PREMIUM badge and a gold price',
        (tester) async {
      await tester.pumpWidget(_card(_course(50000)));

      expect(find.byType(PremiumBadge), findsOneWidget);
      expect(find.text('PREMIUM'), findsOneWidget);
      expect(find.text('₹50,000'), findsOneWidget);
    });

    testWidgets('an ordinary course has no badge', (tester) async {
      await tester.pumpWidget(_card(_course(4999)));

      expect(find.byType(PremiumBadge), findsNothing);
      expect(find.text('₹4,999'), findsOneWidget);
    });

    testWidgets('a purchased premium course keeps the badge', (tester) async {
      await tester.pumpWidget(_card(_course(50000, hasAccess: true)));

      expect(find.byType(PremiumBadge), findsOneWidget);
      // Purchased cards show the access chip instead of the price.
      expect(find.text('Lifetime access'), findsOneWidget);
      expect(find.text('₹50,000'), findsNothing);
    });
  });
}
