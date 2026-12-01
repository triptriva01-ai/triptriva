import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../widgets/partner/partner_theme.dart';
import '../account_settings/widgets/settings_widgets.dart';
import 'legal_document.dart';

/// Shows one of the bundled legal documents (route argument: [LegalDoc]).
class LegalView extends StatefulWidget {
  const LegalView({super.key});

  @override
  State<LegalView> createState() => _LegalViewState();
}

class _LegalViewState extends State<LegalView> {
  late final LegalDoc _doc;
  late final Future<LegalDocument> _loading;

  @override
  void initState() {
    super.initState();
    final arg = Get.arguments;
    _doc = arg is LegalDoc ? arg : LegalDoc.userTerms;
    _loading = LegalDocument.load(_doc);
  }

  @override
  Widget build(BuildContext context) {
    return SettingsPage(
      title: _doc.label,
      onBack: Get.back,
      child: FutureBuilder<LegalDocument>(
        future: _loading,
        builder: (context, snapshot) {
          final document = snapshot.data;
          if (document == null) {
            return Center(
              child: snapshot.hasError
                  ? const Text('Could not open this document.')
                  : const CircularProgressIndicator(),
            );
          }
          return SelectionArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                PartnerSizes.pagePadding,
                0,
                PartnerSizes.pagePadding,
                40,
              ),
              children: [
                Semantics(
                  header: true,
                  child: Text(document.title, style: _Styles.title),
                ),
                const SizedBox(height: 16),
                for (final block in document.blocks) _Block(block),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Block extends StatelessWidget {
  const _Block(this.block);

  final LegalBlock block;

  @override
  Widget build(BuildContext context) {
    return switch (block) {
      LegalHeading(:final text) => Padding(
        padding: const EdgeInsets.only(top: 18, bottom: 8),
        child: Semantics(
          header: true,
          child: Text(text, style: _Styles.heading),
        ),
      ),
      LegalParagraph(:final text) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(text, style: _Styles.body),
      ),
      LegalTable(:final caption, :final rows) => Padding(
        padding: const EdgeInsets.only(top: 6, bottom: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (caption != null && caption.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(caption, style: _Styles.caption),
              ),
            _Table(rows),
          ],
        ),
      ),
    };
  }
}

/// Two-column policy tables; cells wrap so nothing scrolls sideways.
class _Table extends StatelessWidget {
  const _Table(this.rows);

  final List<List<String>> rows;

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) return const SizedBox.shrink();
    final columns = rows.map((r) => r.length).reduce((a, b) => a > b ? a : b);
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Table(
        border: TableBorder.all(
          color: PartnerPalette.hairline,
          borderRadius: BorderRadius.circular(12),
        ),
        columnWidths: {
          for (var i = 0; i < columns; i++)
            i: FlexColumnWidth(i == 0 ? 1.6 : 1),
        },
        children: [
          for (final (index, row) in rows.indexed)
            TableRow(
              decoration: BoxDecoration(
                color: index == 0 ? const Color(0xFFF1F5F4) : null,
              ),
              children: [
                for (var i = 0; i < columns; i++)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 9,
                    ),
                    child: Text(
                      i < row.length ? row[i] : '',
                      style: index == 0 ? _Styles.tableHead : _Styles.tableCell,
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

abstract final class _Styles {
  static const title = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w700,
    height: 1.3,
    color: PartnerPalette.heading,
  );
  static const heading = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w700,
    height: 1.3,
    color: PartnerPalette.heading,
  );
  static const body = TextStyle(
    fontSize: 14,
    height: 1.5,
    color: PartnerPalette.bodyDark,
  );
  static const caption = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    height: 1.4,
    color: PartnerPalette.heading,
  );
  static const tableHead = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w700,
    color: PartnerPalette.heading,
  );
  static const tableCell = TextStyle(
    fontSize: 13,
    height: 1.35,
    color: PartnerPalette.bodyDark,
  );
}
