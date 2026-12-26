import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../data/models/payout.dart';
import '../../../widgets/partner/partner_page_header.dart';
import '../../../widgets/partner/partner_theme.dart';
import '../controllers/partner_payouts_controller.dart';
import '../../../widgets/partner/gst_registration_fields.dart';
import '../../../widgets/partner/partner_primary_button.dart';
import '../widgets/payout_account_form.dart';
import '../widgets/payout_breakdown.dart';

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
                      if (summary.gst == null) ...[
                        const SizedBox(height: 12),
                        const _GstMissingBanner(),
                      ],
                      const SizedBox(height: 16),
                      _HowItWorks(summary: summary),
                      const SizedBox(height: 24),
                      const Text(
                        'GST details',
                        style: PartnerStyle.sectionTitle,
                      ),
                      const SizedBox(height: 12),
                      controller.isEditingGst.value
                          ? _GstForm(controller: controller)
                          : _GstCard(
                              gst: summary.gst,
                              onEdit: controller.startEditingGst,
                            ),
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

class _GstMissingBanner extends StatelessWidget {
  const _GstMissingBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: PartnerPalette.danger.withValues(alpha: 0.06),
        border: Border.all(color: PartnerPalette.danger.withValues(alpha: 0.4)),
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline, size: 20, color: PartnerPalette.danger),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Payouts are on hold until you tell us whether you are '
              'registered under GST — fill in GST details below.',
              style: TextStyle(color: PartnerPalette.bodyDark, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}

class _GstCard extends StatelessWidget {
  const _GstCard({required this.gst, required this.onEdit});

  final GstRegistration? gst;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final current = gst;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
      decoration: PartnerDecoration.card(radius: 20),
      child: Row(
        children: [
          const Icon(Icons.receipt_long_outlined, color: PartnerPalette.black),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  current == null
                      ? 'Not given yet'
                      : current.registered
                      ? 'Registered under GST'
                      : 'Not registered under GST',
                  style: PartnerStyle.cardTitle,
                ),
                if (current?.registered == true)
                  Text(
                    [
                      current!.gstin,
                      if (current.stateName.isNotEmpty) current.stateName,
                    ].join(' · '),
                    style: PartnerStyle.cardMeta,
                  ),
                const Text(
                  'A change applies to bookings paid from then on.',
                  style: PartnerStyle.cardMeta,
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: onEdit,
            child: Text(current == null ? 'Add' : 'Change'),
          ),
        ],
      ),
    );
  }
}

class _GstForm extends StatelessWidget {
  const _GstForm({required this.controller});

  final PartnerPayoutsController controller;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final saving = controller.isSavingGst.value;
      final hasAnswer = controller.summary.value?.gst != null;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Are you registered under GST?',
            style: PartnerStyle.cardTitle,
          ),
          const SizedBox(height: 12),
          GstRegistrationFields(
            registered: controller.gstRegistered.value,
            onRegisteredChanged: controller.setGstRegistered,
            gstin: controller.gstin,
            onGstinChanged: controller.onGstinChanged,
            stateCode: controller.gstStateCode.value,
            onStateChanged: controller.setGstState,
            error: controller.gstError.value,
          ),
          const SizedBox(height: 16),
          PartnerPrimaryButton(
            label: saving ? 'Saving…' : 'Save GST details',
            expand: true,
            onPressed: saving ? null : controller.saveGst,
          ),
          if (hasAnswer)
            TextButton(
              onPressed: saving ? null : controller.cancelEditingGst,
              child: const Text('Cancel'),
            ),
        ],
      );
    });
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
    final gst = _pct(summary.gstPercent);
    final tcs = _pct(summary.tcsPercent);
    final advance = _pct(summary.advancePercent);
    final lines = [
      'You get the full price you list. Guests see your price plus '
          'TripTriva\'s $commission% commission, and pay the GST at checkout '
          '($gst% on the commission for activities and day cruises, or GST '
          'on the whole stay for stays and overnight houseboats) — nothing '
          'comes out of yours.',
      'We send $advance% of your price as an advance once the guest pays, '
          'and the balance 24 hours before the trip.',
      if (summary.gst?.registered != false)
        'As you are GST-registered, $tcs% TCS on your price is taken from '
            'the balance and filed against your GSTIN — you can claim it in '
            'your GST returns.',
      'If a guest cancels, you keep the same share of your price that the '
          'guest is not refunded.',
    ];
    if (summary.gst == null) {
      lines[2] =
          'If you are GST-registered, $tcs% TCS on your price is taken from '
          'the balance and filed against your GSTIN.';
    }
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
                if (entry.breakdown != null && !entry.isCancelled)
                  PayoutBreakdownLines(breakdown: entry.breakdown!),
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
