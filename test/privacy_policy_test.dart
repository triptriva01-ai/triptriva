import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trip_trivia/app/modules/legal/legal_document.dart';

/// The privacy policies ship inside the app, one for each side.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('user and partner sides get their own privacy policy', () {
    expect(LegalDoc.privacyFor(partner: false), LegalDoc.userPrivacy);
    expect(LegalDoc.privacyFor(partner: true), LegalDoc.partnerPrivacy);
  });

  for (final doc in [LegalDoc.userPrivacy, LegalDoc.partnerPrivacy]) {
    test('${doc.name} loads with its sections and tables', () async {
      final loaded = await LegalDocument.load(doc, bundle: rootBundle);
      expect(loaded.title, contains('Privacy Policy'));
      final headings = loaded.blocks.whereType<LegalHeading>().toList();
      expect(headings.first.text, startsWith('1.'));
      expect(headings.length, 8);
      expect(loaded.blocks.whereType<LegalTable>(), isNotEmpty);
      // No markdown escapes left over from the export.
      final text = loaded.blocks
          .whereType<LegalParagraph>()
          .map((p) => p.text)
          .join(' ');
      expect(text, isNot(contains(r'\[')));
      expect(text, contains('Grievance Officer'));
    });
  }
}
