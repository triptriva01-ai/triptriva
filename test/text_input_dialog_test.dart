import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:trip_trivia/app/widgets/text_input_dialog.dart';

/// Regression: the dialog used to be built around a controller the caller
/// disposed as soon as the dialog's future completed — while the dialog was
/// still animating out — which threw "A TextEditingController was used after
/// being disposed".
void main() {
  Future<Future<String?>> open(WidgetTester tester) async {
    await tester.pumpWidget(const GetMaterialApp(home: Scaffold()));
    final result = TextInputDialog.show(
      title: 'Starting discount',
      initialText: '40',
      suffixText: '%',
      validator: (value) {
        final percent = double.tryParse(value);
        return percent == null || percent > 100 ? 'Enter 0 to 100.' : null;
      },
    );
    await tester.pumpAndSettle();
    return result;
  }

  testWidgets('confirming closes cleanly and returns the text', (tester) async {
    final result = await open(tester);
    await tester.enterText(find.byType(TextField), ' 25 ');
    await tester.tap(find.text('OK'));
    // Step through the exit animation frame by frame: this is where the
    // disposed controller used to be touched.
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(await result, '25');
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('cancel returns null', (tester) async {
    final result = await open(tester);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(await result, isNull);
  });

  testWidgets('invalid input stays open with an error', (tester) async {
    await open(tester);
    await tester.enterText(find.byType(TextField), '150');
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text('Enter 0 to 100.'), findsOneWidget);
  });
}
