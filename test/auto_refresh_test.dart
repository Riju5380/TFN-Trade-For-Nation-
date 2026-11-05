import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tfn/core/widgets/auto_refresh.dart';

Widget _host(Future<void> Function() onRefresh, {bool enabled = true}) {
  return MaterialApp(
    home: TickerMode(
      enabled: enabled,
      child: AutoRefresh(
        interval: const Duration(seconds: 10),
        minGap: const Duration(seconds: 5),
        onRefresh: onRefresh,
        child: const Text('hi'),
      ),
    ),
  );
}

void main() {
  testWidgets('refreshes on every interval while visible', (tester) async {
    var calls = 0;
    await tester.pumpWidget(_host(() async => calls++));
    await tester.pump(const Duration(seconds: 10));
    expect(calls, 1);
    await tester.pump(const Duration(seconds: 10));
    expect(calls, 2);
  });

  testWidgets('does not refresh while hidden (inactive tab)', (tester) async {
    var calls = 0;
    await tester.pumpWidget(_host(() async => calls++, enabled: false));
    await tester.pump(const Duration(seconds: 30));
    expect(calls, 0);
  });

  testWidgets('refreshes when it becomes visible again', (tester) async {
    var calls = 0;
    await tester.pumpWidget(_host(() async => calls++, enabled: false));
    // Hidden for a while, no ticks counted.
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpWidget(_host(() async => calls++, enabled: true));
    await tester.pump();
    expect(calls, 1);
  });

  testWidgets('refreshes on app resume, but not in the background',
      (tester) async {
    var calls = 0;
    await tester.pumpWidget(_host(() async => calls++));
    await tester.pump(const Duration(seconds: 6));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump(const Duration(seconds: 10));
    expect(calls, 0);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(calls, 1);
  });

  testWidgets('skips a tick while the previous refresh is still running',
      (tester) async {
    var calls = 0;
    await tester.pumpWidget(_host(() async {
      calls++;
      // Only the first refresh is slow; later ones finish at once.
      if (calls == 1) await Future<void>.delayed(const Duration(seconds: 25));
    }));
    await tester.pump(const Duration(seconds: 10));
    await tester.pump(const Duration(seconds: 10));
    expect(calls, 1);
    await tester.pump(const Duration(seconds: 10));
    await tester.pump(const Duration(seconds: 10));
    expect(calls, 2);
  });

  testWidgets('swallows errors from onRefresh', (tester) async {
    await tester.pumpWidget(_host(() async => throw Exception('boom')));
    await tester.pump(const Duration(seconds: 10));
    expect(tester.takeException(), isNull);
  });
}
