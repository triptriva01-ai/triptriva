import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../data/models/payout.dart';
import '../../partner_payouts/widgets/payout_breakdown.dart';
import '../constants/admin_constants.dart';
import '../controllers/admin_partner_statement_controller.dart';
import '../widgets/admin_shell.dart';

/// Admin — a partner's payout history.
class AdminPartnerStatementView
    extends GetView<AdminPartnerStatementController> {
  const AdminPartnerStatementView({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => AdminShell(
        title: controller.title.isEmpty
            ? AdminStrings.payoutHistory
            : controller.title,
        currentIndex: controller.currentTab.value,
        onTabSelected: controller.onTabSelected,
        child: RefreshIndicator(
          onRefresh: controller.load,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(
              AdminSizes.pagePadding,
              16,
              AdminSizes.pagePadding,
              AdminSizes.listBottomPadding,
            ),
            children: [
              Obx(() {
                final summary = controller.summary.value;
                if (summary == null) {
                  return controller.isLoading.value
                      ? const Center(child: CircularProgressIndicator())
                      : Text(
                          controller.errorMessage.value,
                          style: AdminStyle.cardMeta,
                        );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AdminCard(
                      child: Row(
                        children: [
                          _Figure(
                            AdminStrings.dueNow,
                            formatRupees(summary.dueNow),
                          ),
                          _Figure(
                            AdminStrings.upcoming,
                            formatRupees(summary.upcoming),
                          ),
                          _Figure(
                            AdminStrings.statementPaid,
                            formatRupees(summary.paidTotal),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      AdminStrings.payoutHistory,
                      style: AdminStyle.cardTitle,
                    ),
                    const SizedBox(height: 8),
                    if (summary.entries.isEmpty)
                      const Text(
                        AdminStrings.statementEmpty,
                        style: AdminStyle.cardMeta,
                      )
                    else
                      for (final entry in summary.entries) ...[
                        _EntryRow(entry: entry),
                        const Divider(height: 1),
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

class _Figure extends StatelessWidget {
  const _Figure(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AdminStyle.cardMeta),
          const SizedBox(height: 2),
          Text(value, style: AdminStyle.cardTitle),
        ],
      ),
    );
  }
}

class _EntryRow extends StatelessWidget {
  const _EntryRow({required this.entry});

  final PayoutEntry entry;

  static const _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  static String _day(DateTime? d) =>
      d == null ? '' : '${d.day} ${_months[d.month - 1]} ${d.year}';

  @override
  Widget build(BuildContext context) {
    final when = entry.isPaid
        ? 'Paid ${_day(entry.paidAt)}'
              '${entry.reference.isEmpty ? '' : ' · UTR ${entry.reference}'}'
        : entry.isCancelled
        ? 'Not owed — booking cancelled'
        : 'Due ${_day(entry.dueAt)}';
    final colour = entry.isCancelled
        ? AdminPalette.muted
        : entry.isRecovery
        ? Colors.red
        : entry.isPaid
        ? AdminPalette.green
        : AdminPalette.heading;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.listingTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AdminStyle.cardOwner,
                ),
                Text(
                  '${entry.kindLabel} · trip ${_day(entry.bookingDate)}',
                  style: AdminStyle.cardMeta,
                ),
                Text(when, style: AdminStyle.cardMeta),
                if (entry.breakdown != null && !entry.isCancelled)
                  PayoutBreakdownLines(breakdown: entry.breakdown!),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                formatRupees(entry.amount),
                style: TextStyle(
                  color: colour,
                  fontWeight: FontWeight.w600,
                  decoration: entry.isCancelled
                      ? TextDecoration.lineThrough
                      : null,
                ),
              ),
              Text(entry.statusLabel, style: AdminStyle.cardMeta),
            ],
          ),
        ],
      ),
    );
  }
}
