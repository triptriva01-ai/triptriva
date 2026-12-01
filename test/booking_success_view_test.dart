import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:trip_trivia/app/modules/payment/bindings/payment_bindings.dart';
import 'package:trip_trivia/app/modules/payment/constants/payment_constants.dart';
import 'package:trip_trivia/app/modules/payment/controllers/payment_controller.dart';
import 'package:trip_trivia/app/modules/payment/views/booking_success_view.dart';

/// The reservation-successful screen used to show only its top half: its
/// Stack took the photo's height and clipped everything below.
void main() {
  const bookingId = 'GYZ9948563201928';

  Future<void> open(
    WidgetTester tester, {
    required Size screen,
    double textScale = 1,
    bool reduceMotion = false,
  }) async {
    tester.view.physicalSize = screen;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    addTearDown(Get.reset);

    await tester.pumpWidget(
      GetMaterialApp(
        home: const Scaffold(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(textScale),
            disableAnimations: reduceMotion,
          ),
          child: child!,
        ),
        getPages: [
          GetPage(
            name: '/success',
            page: () => const BookingSuccessView(),
            binding: BookingSuccessBinding(),
          ),
        ],
      ),
    );
    Get.toNamed(
      '/success',
      arguments: const BookingSuccessArgs(bookingId: bookingId),
    );
  }

  /// Everything the design shows, fully on screen.
  void expectComplete(WidgetTester tester, Size screen) {
    final bounds = Offset.zero & screen;
    for (final finder in [
      find.text(PaymentStrings.success),
      find.text(PaymentStrings.bookingCompleted),
      find.text(PaymentStrings.bookingId(bookingId)),
      find.text(PaymentStrings.goToExplore),
      find.text(PaymentStrings.goToReserve),
      find.bySemanticsLabel('Booking confirmed'),
    ]) {
      expect(finder, findsOneWidget);
      final rect = tester.getRect(finder);
      expect(
        bounds.contains(rect.topLeft) && bounds.contains(rect.bottomRight),
        isTrue,
        reason: '$finder is cut off at $rect',
      );
    }
  }

  for (final (name, screen, scale) in [
    ('the recorded phone', const Size(380, 776), 1.0),
    ('a small phone with large text', const Size(320, 568), 1.3),
  ]) {
    testWidgets('plays through and shows everything on $name', (tester) async {
      await open(tester, screen: screen, textScale: scale);
      await tester.pump(); // first frame; the reveal starts on ready

      final reveal = Get.find<BookingSuccessController>().reveal;
      await tester.pump(const Duration(milliseconds: 600));
      expect(
        reveal.isAnimating,
        isTrue,
        reason: 'the reveal should be playing',
      );

      await tester.pumpAndSettle();
      expect(reveal.isCompleted, isTrue);
      expect(tester.takeException(), isNull);
      expectComplete(tester, screen);
    });
  }

  testWidgets('reduced motion shows the finished screen at once', (
    tester,
  ) async {
    await open(tester, screen: const Size(380, 776), reduceMotion: true);
    await tester.pump();
    await tester.pump();

    expect(Get.find<BookingSuccessController>().reveal.value, 1);
    expect(tester.takeException(), isNull);
  });
}
