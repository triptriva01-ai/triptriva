import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trip_trivia/app/modules/booking_detail/widgets/write_review_sheet.dart';

void main() {
  for (final scale in [1.0, 1.5]) {
    testWidgets('review sheet fits a short space (text x$scale)', (tester) async {
      tester.view.physicalSize = const Size(320, 297);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(
            size: const Size(320, 297),
            textScaler: TextScaler.linear(scale),
          ),
          child: const Scaffold(
            body: Align(
              alignment: Alignment.bottomCenter,
              child: WriteReviewSheet(),
            ),
          ),
        ),
      ));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}
