import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../data/models/payout.dart';
import '../../../widgets/partner/partner_page_header.dart';
import '../../../widgets/partner/partner_theme.dart';
import '../controllers/partner_payouts_controller.dart';
import '../widgets/payout_account_form.dart';

/// Partner — Payouts: totals, how the split works, where the money goes, and
/// the statement.
class PartnerPayoutsView extends GetView<PartnerPayoutsController> {
  const PartnerPayoutsView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PartnerPalette.white,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const SizedBox(height: 12),
            PartnerPageHeader(title: 'Payouts', onBack: controller.goBack),
            Expanded(
              child: RefreshIndicator(
                onRefresh: controller.load,
                child: Obx(() {
                  final summary = controller.summary.value;
                  if (summary == null) {
                    return ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(PartnerSizes.pagePadding),
                      children: [
                        const SizedBox(height: 60),
                        if (controller.isLoading.value)
                          const Center(child: CircularProgressIndicator())
                        else
                          Text(
                            controller.errorMessage.value,
                            textAlign: TextAlign.center,
                            style: PartnerStyle.emptyMessage,
                          ),
                      ],
                    );
                  }

                  return ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(
                      PartnerSizes.pagePadding,
                      20,
                      PartnerSizes.pagePadding,
                      40,
                    ),
                    children: [
                      _Totals(summary: summary),
                      const SizedBox(height: 16),
                      _HowItWorks(summary: summary),
                      const SizedBox(height: 24),
                      const Text(
                        'Where we send your money',
                        style: PartnerStyle.sectionTitle,
                      ),
                      const SizedBox(height: 12),
                      controller.isEditingAccount.value
                          ? PayoutAccountForm(controller: controller)
                          : PayoutAccountCard(
                              account: summary.account,
                              onEdit: controller.startEditing,
                              onCheck: controller.checkVerification,
                            ),
                      const SizedBox(height: 28),
                      const Text('Statement', style: PartnerStyle.sectionTitle),
                      const SizedBox(height: 12),
                      if (summary.entries.isEmpty)
                        const Text(
                          'Payouts appear here once guests book and pay.',
                          style: PartnerStyle.cardMeta,
                        )
                      else
                        for (final entry in summary.entries) ...[
                          _EntryRow(entry: entry),
                          const Divider(
                            height: 1,
                            color: PartnerPalette.hairline,
                          ),
                        ],
                    ],
                  );
                }),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Totals extends StatelessWidget {
  const _Totals({required this.summary});

  final PayoutSummary summary;

  @override
  Widget build(BuildContext context) {
    final owes = summary.dueNow < 0;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: PartnerGradients.prime,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            owes ? 'To be recovered' : 'Due to you now',
            style: const TextStyle(color: PartnerPalette.white, fontSize: 14),
          ),
          const SizedBox(height: 4),
          Text(
            formatRupees(summary.dueNow.abs()),
            style: const TextStyle(
              color: PartnerPalette.white,
              fontSize: 30,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (owes)
            const Padding(
              padding: EdgeInsets.only(top: 4),
              child: Text(
                'An advance for a cancelled booking comes off your next payout.',
                style: TextStyle(color: PartnerPalette.white, fontSize: 12),
              ),
            ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _Figure(
                  label: 'Upcoming',
                  value: formatRupees(summary.upcoming),
                ),
              ),
              Expanded(
                child: _Figure(
                  label: 'Paid so far',
                  value: formatRupees(summary.paidTotal),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Figure extends StatelessWidget {
  const _Figure({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(color: PartnerPalette.white, fontSize: 12),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(
            color: PartnerPalette.white,
            fontSize: 17,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _HowItWorks extends StatelessWidget {
  const _HowItWorks({required this.summary});

  final PayoutSummary summary;

  static String _pct(double value) =>
      value == value.roundToDouble() ? value.toStringAsFixed(0) : '$value';

  @override
  Widget build(BuildContext context) {
    final commission = _pct(summary.commissionPercent);
    final advance = _pct(summary.advancePercent);
    final lines = [
      'TripTriva keeps $commission% of what the guest pays; the rest is yours.',
      '$advance% of your share is sent as an advance once the guest pays.',
      "The balance is sent on the guest's check-in date.",
      'If a guest cancels, you keep your share of whatever is not refunded '
          'under your cancellation policy.',
    ];
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: PartnerDecoration.card(radius: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('How you get paid', style: PartnerStyle.cardTitle),
          const SizedBox(height: 8),
          for (final line in lines)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('•  ', style: PartnerStyle.cardMeta),
                  Expanded(child: Text(line, style: PartnerStyle.cardMeta)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _EntryRow extends StatelessWidget {
  const _EntryRow({required this.entry});

  final PayoutEntry entry;

  static String _day(DateTime? date) {
    if (date == null) return '';
    const months = [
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
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    final when = entry.isPaid
        ? 'Paid ${_day(entry.paidAt)}'
              '${entry.reference.isEmpty ? '' : ' · Ref ${entry.reference}'}'
        : entry.isCancelled
        ? 'Not owed — booking cancelled'
        : 'Due ${_day(entry.dueAt)}';
    final color = entry.isCancelled
        ? PartnerPalette.mutedStrong
        : entry.isRecovery
        ? PartnerPalette.danger
        : entry.isPaid
        ? PartnerPalette.positive
        : PartnerPalette.heading;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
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
                  style: PartnerStyle.cardTitle,
                ),
                const SizedBox(height: 2),
                Text(
                  '${entry.kindLabel} · booking ${_day(entry.bookingDate)}',
                  style: PartnerStyle.cardMeta,
                ),
                Text(when, style: PartnerStyle.cardMeta),
                if (entry.note.isNotEmpty && entry.kind == 'adjustment')
                  Text(entry.note, style: PartnerStyle.cardMeta),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                formatRupees(entry.amount),
                style: TextStyle(
                  color: color,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  decoration: entry.isCancelled
                      ? TextDecoration.lineThrough
                      : null,
                ),
              ),
              const SizedBox(height: 2),
              Text(entry.statusLabel, style: PartnerStyle.cardMeta),
            ],
          ),
        ],
      ),
    );
  }
}
