import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:trip_trivia/app/modules/legal/legal_document.dart';
import 'package:trip_trivia/app/modules/legal/legal_view.dart';

/// The user and partner terms are bundled, load, and read on a small phone.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('user terms load with their sections and refund tables', () async {
    final doc = await LegalDocument.load(LegalDoc.userTerms);
    expect(doc.title, contains('User Terms'));
    final headings = doc.blocks.whereType<LegalHeading>().map((h) => h.text);
    expect(headings, contains('4. Payment, Pricing, Cancellation & No-Shows'));
    expect(headings, contains('16. Acceptance'));
    final tables = doc.blocks.whereType<LegalTable>().toList();
    expect(tables, hasLength(3));
    expect(tables.first.caption, contains('Policy A'));
    expect(tables.first.rows.first, [
      'Cancellation time before check-in',
      'Customer refund',
    ]);
  });

  test('partner terms load, including Schedule A', () async {
    final doc = await LegalDocument.load(LegalDoc.partnerTerms);
    expect(doc.title, contains('Partner Terms'));
    final headings = doc.blocks.whereType<LegalHeading>().map((h) => h.text);
    expect(headings, contains('5. Payments & Commission'));
    expect(headings.any((h) => h.startsWith('Schedule A')), isTrue);
    expect(doc.blocks.whereType<LegalTable>(), hasLength(3));
  });

  test('each side gets its own terms', () {
    expect(LegalDoc.termsFor(partner: false), LegalDoc.userTerms);
    expect(LegalDoc.termsFor(partner: true), LegalDoc.partnerTerms);
  });

  for (final doc in LegalDoc.values) {
    testWidgets(
      '${doc.name} reads end to end on a small phone with large text',
      (tester) async {
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        addTearDown(Get.reset);

        await tester.pumpWidget(
          GetMaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: const TextScaler.linear(1.3)),
              child: child!,
            ),
            home: const Scaffold(),
            getPages: [GetPage(name: '/legal', page: () => const LegalView())],
          ),
        );
        Get.toNamed('/legal', arguments: doc);
        await tester.pump();
        // The document loads from the asset bundle in real time.
        for (
          var i = 0;
          i < 30 && find.byType(ListView).evaluate().isEmpty;
          i++
        ) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 100)),
          );
          await tester.pump();
        }
        await tester.pumpAndSettle();

        final list = find.byType(Scrollable).first;
        await tester.scrollUntilVisible(
          find.textContaining('All Rights Reserved'),
          600,
          scrollable: list,
          maxScrolls: 200,
        );
        expect(tester.takeException(), isNull);
      },
    );
  }
}
