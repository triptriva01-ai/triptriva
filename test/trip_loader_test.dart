import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:trip_trivia/app/widgets/trip_loader.dart';

/// Publishing a listing runs under [TripLoader.during]: the screen behind
/// must not take taps, and closing the wizard afterwards must close the
/// wizard, not the (already gone) loader.
void main() {
  testWidgets('blocks the screen until the task finishes', (tester) async {
    var taps = 0;
    await tester.pumpWidget(GetMaterialApp(
      home: const Scaffold(body: Text('home')),
      getPages: [
        GetPage(
          name: '/wizard',
          page: () => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () => taps++,
                child: const Text('Publish'),
              ),
            ),
          ),
        ),
      ],
    ));
    Get.toNamed('/wizard');
    await tester.pumpAndSettle();

    final server = Completer<String>();
    final result = TripLoader.during(() => server.future);
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byType(TripLoader), findsOneWidget);
    await tester.tap(find.text('Publish'), warnIfMissed: false);
    expect(taps, 0, reason: 'the wizard must not react while submitting');

    // Back is swallowed too.
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(TripLoader), findsOneWidget);

    server.complete('submitted');
    expect(await result, 'submitted');
    await tester.pumpAndSettle();
    expect(find.byType(TripLoader), findsNothing);
    expect(find.text('Publish'), findsOneWidget, reason: 'still on the wizard');

    // What publish() does next: leave the wizard.
    Get.back<void>();
    await tester.pumpAndSettle();
    expect(find.text('home'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a failed task still removes the loader', (tester) async {
    await tester.pumpWidget(const GetMaterialApp(home: Scaffold()));
    final failing = TripLoader.during<void>(() async {
      await Future<void>.delayed(const Duration(milliseconds: 100));
      throw StateError('server said no');
    });
    // Attach the expectation before the error arrives, or it counts as unhandled.
    final failed = expectLater(failing, throwsStateError);
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.byType(TripLoader), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 100));
    await failed;
    await tester.pumpAndSettle();
    expect(find.byType(TripLoader), findsNothing);
  });
}
