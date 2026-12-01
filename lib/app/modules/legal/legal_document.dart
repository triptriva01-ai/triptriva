import 'dart:convert';

import 'package:flutter/services.dart';

/// The legal documents bundled with the app, as `assets/legal/*.json`:
/// the terms come from the company's Word documents, the privacy policies
/// from the TripTriva privacy policy docs. To update one, replace the JSON
/// (same shape) and rebuild.
enum LegalDoc {
  userTerms('assets/legal/user_terms.json', 'Terms and conditions'),
  partnerTerms(
    'assets/legal/partner_terms.json',
    'Partner terms and conditions',
  ),
  userPrivacy('assets/legal/user_privacy.json', 'Privacy policy'),
  partnerPrivacy('assets/legal/partner_privacy.json', 'Partner privacy policy');

  const LegalDoc(this.asset, this.label);

  final String asset;

  /// What a link to it says.
  final String label;

  /// The terms for whichever side of the app someone is on.
  static LegalDoc termsFor({required bool partner}) =>
      partner ? partnerTerms : userTerms;

  /// The privacy policy for whichever side of the app someone is on.
  static LegalDoc privacyFor({required bool partner}) =>
      partner ? partnerPrivacy : userPrivacy;
}

sealed class LegalBlock {
  const LegalBlock();

  factory LegalBlock.fromJson(Map<String, dynamic> json) {
    switch (json['type']) {
      case 'heading':
        return LegalHeading('${json['text'] ?? ''}');
      case 'table':
        final rows = json['rows'] is List ? json['rows'] as List : const [];
        return LegalTable(
          caption: json['caption'] as String?,
          rows: [
            for (final row in rows.whereType<List>())
              [for (final cell in row) '$cell'],
          ],
        );
      default:
        return LegalParagraph('${json['text'] ?? ''}');
    }
  }
}

class LegalHeading extends LegalBlock {
  const LegalHeading(this.text);
  final String text;
}

class LegalParagraph extends LegalBlock {
  const LegalParagraph(this.text);
  final String text;
}

/// First row is the header.
class LegalTable extends LegalBlock {
  const LegalTable({required this.rows, this.caption});
  final String? caption;
  final List<List<String>> rows;
}

class LegalDocument {
  const LegalDocument({required this.title, required this.blocks});

  final String title;
  final List<LegalBlock> blocks;

  static Future<LegalDocument> load(LegalDoc doc, {AssetBundle? bundle}) async {
    final raw = await (bundle ?? rootBundle).loadString(doc.asset);
    final json = jsonDecode(raw) as Map<String, dynamic>;
    final blocks = json['blocks'] is List ? json['blocks'] as List : const [];
    return LegalDocument(
      title: '${json['title'] ?? doc.label}',
      blocks: [
        for (final block in blocks.whereType<Map>())
          LegalBlock.fromJson(block.cast<String, dynamic>()),
      ],
    );
  }
}
