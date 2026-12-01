import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trip_trivia/app/data/constants/api_endpoints.dart';
import 'package:trip_trivia/app/modules/partner_onboarding/controllers/partner_onboarding_controller.dart';
import 'package:trip_trivia/app/modules/partner_onboarding/widgets/onboarding_verify_steps.dart';

/// Partner ID and licence photos are collected lawfully: no Aadhaar, an
/// explicit unticked consent box, and private references only.
void main() {
  test('Aadhaar is not offered as an identity document', () {
    final names = PartnerOnboardingController.identityDocuments
        .map((d) => d.toLowerCase());
    expect(names.any((d) => d.contains('aadha')), isFalse);
    expect(names, contains('passport'));
  });

  test('documents are fetched by reference from the admin-only endpoint', () {
    expect(
      AdminPartnerApplicationEndpoints.document('doc:documents/u1/a b.png'),
      '/api/admin/documents?ref=doc%3Adocuments%2Fu1%2Fa+b.png',
    );
  });

  testWidgets('consent starts unticked and toggles on tap', (tester) async {
    var agreed = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => DocumentConsentBox(
              agreed: agreed,
              onChanged: (value) => setState(() => agreed = value),
            ),
          ),
        ),
      ),
    );

    expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isFalse);
    expect(find.textContaining('do not upload Aadhaar'), findsOneWidget);

    await tester.tap(find.text(DocumentConsentBox.agreement));
    await tester.pump();
    expect(agreed, isTrue);
    expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isTrue);
  });
}
