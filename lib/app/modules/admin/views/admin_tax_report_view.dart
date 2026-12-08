import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../data/models/gst.dart';
import '../../../data/models/payout.dart' show formatRupees;
import '../constants/admin_constants.dart';
import '../controllers/admin_tax_report_controller.dart';
import '../widgets/admin_shell.dart';

/// Admin — GST & TCS for a month: totals, TCS by GSTIN, and commission and
/// GST on commission by partner.
class AdminTaxReportView extends GetView<AdminTaxReportController> {
  const AdminTaxReportView({super.key});

  static const _months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => AdminShell(
        title: 'GST & TCS report',
        currentIndex: controller.currentTab.value,
        onTabSelected: controller.onTabSelected,
        child: RefreshIndicator(
          onRefresh: controller.load,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(
              AdminSizes.pagePadding,
              12,
              AdminSizes.pagePadding,
              AdminSizes.listBottomPadding,
            ),
            children: [
              Obx(() {
                final month = controller.month.value;
                return Row(
                  children: [
                    IconButton(
                      onPressed: controller.previousMonth,
                      icon: const Icon(Icons.chevron_left),
                      tooltip: 'Previous month',
                    ),
                    Expanded(
                      child: Text(
                        '${_months[month.month - 1]} ${month.year}',
                        textAlign: TextAlign.center,
                        style: AdminStyle.cardTitle,
                      ),
                    ),
                    IconButton(
                      onPressed: controller.isCurrentMonth
                          ? null
                          : controller.nextMonth,
                      icon: const Icon(Icons.chevron_right),
                      tooltip: 'Next month',
                    ),
                  ],
                );
              }),
              const Text(
                'Bookings paid and cancellations made in the month (India '
                'time). A cancellation reverses its share of commission, GST '
                'and TCS in the month it happens.',
                style: AdminStyle.cardMeta,
              ),
              const SizedBox(height: 16),
              Obx(() {
                if (controller.isLoading.value) {
                  return const Padding(
                    padding: EdgeInsets.only(top: 40),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                final report = controller.report.value;
                if (report == null) {
                  return Text(
                    controller.errorMessage.value,
                    style: AdminStyle.cardMeta,
                  );
                }
                if (report.rows.isEmpty) {
                  return const Text(
                    'No bookings were paid or cancelled this month.',
                    style: AdminStyle.cardMeta,
                  );
                }
                final tcsRows = report.tcsRows;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AdminCard(child: _Figures(row: report.totals, total: true)),
                    const SizedBox(height: 20),
                    const Text('TCS by GSTIN', style: AdminStyle.cardTitle),
                    const SizedBox(height: 8),
                    if (tcsRows.isEmpty)
                      const Text(
                        'No TCS this month: no bookings of GST-registered '
                        'partners.',
                        style: AdminStyle.cardMeta,
                      )
                    else
                      for (final row in tcsRows) ...[
                        AdminCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(row.gstin, style: AdminStyle.cardTitle),
                              Text(row.title, style: AdminStyle.cardMeta),
                              const SizedBox(height: 6),
                              _Line(
                                'Taxable value (booking value)',
                                formatRupees(row.bookingValue),
                              ),
                              _Line('TCS', formatRupees(row.tcs), bold: true),
                            ],
                          ),
                        ),
                        const SizedBox(height: AdminSizes.listGap),
                      ],
                    const SizedBox(height: 20),
                    const Text(
                      'Commission & GST by partner',
                      style: AdminStyle.cardTitle,
                    ),
                    const SizedBox(height: 8),
                    for (final row in report.rows) ...[
                      AdminCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(row.title, style: AdminStyle.cardTitle),
                            Text(
                              row.gstin.isEmpty
                                  ? 'No GSTIN'
                                  : 'GSTIN ${row.gstin}',
                              style: AdminStyle.cardMeta,
                            ),
                            const SizedBox(height: 6),
                            _Figures(row: row),
                          ],
                        ),
                      ),
                      const SizedBox(height: AdminSizes.listGap),
                    ],
                  ],
                );
              }),
            ],
          ),
        ),
      ),
    );
  }
}

class _Figures extends StatelessWidget {
  const _Figures({required this.row, this.total = false});

  final TaxReportRow row;
  final bool total;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (total) const Text('Totals', style: AdminStyle.cardTitle),
        _Line(
          'Bookings paid · cancelled',
          '${row.bookings} · ${row.cancellations}',
        ),
        _Line('Booking value', formatRupees(row.bookingValue)),
        _Line('Commission', formatRupees(row.commission)),
        _Line('GST on commission', formatRupees(row.gstOnCommission)),
        _Line('TCS', formatRupees(row.tcs)),
        _Line(
          'Net payout to partners',
          formatRupees(row.netPayout),
          bold: true,
        ),
      ],
    );
  }
}

class _Line extends StatelessWidget {
  const _Line(this.label, this.value, {this.bold = false});

  final String label;
  final String value;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(child: Text(label, style: AdminStyle.cardMeta)),
          Text(value, style: bold ? AdminStyle.cardOwner : AdminStyle.cardMeta),
        ],
      ),
    );
  }
}
