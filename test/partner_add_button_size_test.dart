import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trip_trivia/app/widgets/partner/partner_primary_button.dart';

/// My Business and My Reservations float "+ Add Activity" / "+ Add manual
/// slot" over their lists. A floatingActionButton may grow to most of the
/// screen, so the button must hug its label rather than fill the space.
void main() {
  Future<Size> floatingSize(WidgetTester tester, String label) async {
    tester.view.physicalSize = const Size(375, 812);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: ListView(children: const [Text('a listing')]),
        floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
        floatingActionButton: PartnerPrimaryButton.add(
          label: label,
          onPressed: () {},
        ),
      ),
    ));
    expect(tester.takeException(), isNull);
    return tester.getSize(find.byType(PartnerPrimaryButton));
  }

  for (final label in ['Add Activity', 'Add manual slot']) {
    testWidgets('"$label" stays button-sized when floating', (tester) async {
      final size = await floatingSize(tester, label);
      expect(size.height, lessThan(80), reason: 'was ~screen height');
      // Tests draw every glyph as a square, so compare with the label
      // itself: the badge, gaps and padding add well under 100 px.
      final text = tester.getSize(find.text(label));
      expect(size.width, lessThan(text.width + 100),
          reason: 'should hug its label');
    });
  }

  testWidgets('an expanded button still fills the width', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              PartnerPrimaryButton(
                label: 'Save details',
                onPressed: () {},
                expand: true,
              ),
            ],
          ),
        ),
      ),
    ));
    final size = tester.getSize(find.byType(PartnerPrimaryButton));
    expect(size.width, 800 - 40);
    expect(size.height, 60);
  });
}
