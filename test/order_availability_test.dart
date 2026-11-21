import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tfn/features/trading/models/instrument_model.dart';
import 'package:tfn/features/trading/providers/order_availability_provider.dart';
import 'package:tfn/features/trading/widgets/order_sheet.dart';

/// Tests that the order sheet only offers the order types and options the
/// backend currently allows (see [OrderAvailability]).
void main() {
  /// A small sample instrument for the sheet to trade.
  const instrument = Instrument(
    symbol: 'TESTFUT',
    name: 'Test Future',
    price: 100,
    changeAmount: 1,
    changePercent: 1,
    high: 101,
    low: 99,
    prevClose: 99,
    segment: MarketSegment.futures,
  );

  /// Pumps the order sheet inside a [ProviderScope] with the given
  /// availability, then opens the Order Type dropdown.
  Future<void> openOrderTypes(
      WidgetTester tester, OrderAvailability availability) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          orderAvailabilityProvider.overrideWith((ref) => availability),
        ],
        child: MaterialApp(
          home: Scaffold(body: OrderSheet(instrument: instrument)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Market (Instant LTP)'));
    await tester.pumpAndSettle();
  }

  testWidgets('Phase 6b on: SL, SL-M and the GTT option appear',
      (WidgetTester tester) async {
    await openOrderTypes(
      tester,
      const OrderAvailability(stopOrdersEnabled: true, gttEnabled: true),
    );
    expect(find.text('Limit (Specified Price)'), findsOneWidget);
    expect(find.text('SL (Stop-Limit)'), findsOneWidget);
    expect(find.text('SL-M (Stop-Market)'), findsOneWidget);
    // The GTT checkbox sits behind the open dropdown but is in the tree.
    expect(find.textContaining('GTT'), findsOneWidget);
  });

  testWidgets('limit_orders_disabled: Limit is hidden, Market stays',
      (WidgetTester tester) async {
    await openOrderTypes(
      tester,
      const OrderAvailability(limitEnabled: false),
    );
    expect(find.text('Limit (Specified Price)'), findsNothing);
    expect(find.text('Market (Instant LTP)'), findsWidgets);
  });
}
