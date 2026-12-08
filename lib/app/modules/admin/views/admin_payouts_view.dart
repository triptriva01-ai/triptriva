import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../data/models/payout.dart';
import '../../../routes/app_pages.dart';
import '../constants/admin_constants.dart';
import '../controllers/admin_payouts_controller.dart';
import '../widgets/admin_shell.dart';

/// Admin — partner payouts: who is owed what, and where to send it.
class AdminPayoutsView extends GetView<AdminPayoutsController> {
  const AdminPayoutsView({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => AdminShell(
        title: AdminStrings.partnerPayouts,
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
                final rows = controller.accountsToVerify.toList();
                if (rows.isEmpty) return const SizedBox.shrink();
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      AdminStrings.accountsToVerify,
                      style: AdminStyle.cardTitle,
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      AdminStrings.accountsToVerifyHint,
                      style: AdminStyle.cardMeta,
                    ),
                    const SizedBox(height: 12),
                    for (final row in rows) ...[
                      _AccountReviewCard(row: row, controller: controller),
                      const SizedBox(height: AdminSizes.listGap),
                    ],
                    const SizedBox(height: 12),
                  ],
                );
              }),
              Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton.icon(
                  onPressed: () => Get.toNamed(Routes.ADMIN_TAX_REPORT),
                  icon: const Icon(Icons.summarize_outlined, size: 18),
                  label: const Text('GST & TCS report'),
                ),
              ),
              const SizedBox(height: 12),
              Obx(
                () => Text(
                  controller.autoEnabled.value
                      ? AdminStrings.autoPayoutsOnHint
                      : AdminStrings.payoutsHint,
                  style: AdminStyle.cardMeta,
                ),
              ),
              const SizedBox(height: 16),
              Obx(() {
                if (controller.isLoading.value) {
                  return const Center(child: CircularProgressIndicator());
                }
                final error = controller.errorMessage.value;
                final partners = controller.partners.toList();
                if (partners.isEmpty) {
                  return Text(
                    error.isNotEmpty ? error : AdminStrings.noPayoutsDue,
                    style: AdminStyle.cardMeta,
                  );
                }
                return Column(
                  children: [
                    for (final partner in partners) ...[
                      _PartnerCard(partner: partner, controller: controller),
                      const SizedBox(height: AdminSizes.listGap),
                    ],
                  ],
                );
              }),
              const SizedBox(height: 12),
              _TransfersSection(controller: controller),
            ],
          ),
        ),
      ),
    );
  }
}

class _PartnerCard extends StatelessWidget {
  const _PartnerCard({required this.partner, required this.controller});

  final AdminPartnerPayout partner;
  final AdminPayoutsController controller;

  @override
  Widget build(BuildContext context) {
    return AdminCard(
      child: Obx(() {
        final expanded = controller.expandedId.value == partner.partnerId;
        final busy = controller.busyId.value == partner.partnerId;
        final account = partner.account;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => controller.toggle(partner),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          partner.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AdminStyle.cardTitle,
                        ),
                        if (partner.businessName.isNotEmpty &&
                            partner.partnerName.isNotEmpty)
                          Text(partner.partnerName, style: AdminStyle.cardMeta),
                        const SizedBox(height: 6),
                        Text(
                          partner.dueNow < 0
                              ? '${AdminStrings.toRecover} '
                                    '${formatRupees(-partner.dueNow)}'
                              : '${AdminStrings.dueNow} '
                                    '${formatRupees(partner.dueNow)}',
                          style: AdminStyle.cardCategory,
                        ),
                        Text(
                          '${AdminStrings.upcoming} '
                          '${formatRupees(partner.upcoming)}',
                          style: AdminStyle.cardMeta,
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    expanded ? Icons.expand_less : Icons.expand_more,
                    color: AdminPalette.navInactive,
                  ),
                ],
              ),
            ),
            if (expanded) ...[
              const SizedBox(height: 12),
              if (account == null)
                const Text(
                  AdminStrings.noPayoutAccount,
                  style: AdminStyle.cardMeta,
                )
              else ...[
                _CopyLine(
                  label: AdminStrings.accountHolder,
                  value: account.accountHolderName,
                  controller: controller,
                ),
                if (account.isUpi)
                  _CopyLine(
                    label: AdminStrings.upiId,
                    value: account.upiId,
                    controller: controller,
                  )
                else ...[
                  _CopyLine(
                    label: AdminStrings.accountNumber,
                    value: account.accountNumber,
                    controller: controller,
                  ),
                  _CopyLine(
                    label: AdminStrings.ifsc,
                    value: account.ifsc,
                    controller: controller,
                  ),
                  if (account.bankName.isNotEmpty)
                    _CopyLine(
                      label: AdminStrings.bankName,
                      value: account.bankName,
                      controller: controller,
                    ),
                ],
                _CopyLine(
                  label: 'Bank check',
                  value: account.isVerified
                      ? (account.registeredName.isEmpty
                            ? 'Verified (bank gave no name)'
                            : 'Verified · name at bank: ${account.registeredName}')
                      : account.isPending
                      ? 'Waiting for your check (see above)'
                      : 'Not verified',
                  controller: controller,
                  copyable: false,
                ),
              ],
              _CopyLine(
                label: 'GST',
                value:
                    partner.gst?.summary ??
                    'Not given yet — payouts on hold until the partner answers',
                controller: controller,
                copyable: false,
              ),
              _CopyLine(
                label: AdminStrings.contact,
                value: [
                  partner.phone,
                  partner.email,
                ].where((part) => part.isNotEmpty).join(' · '),
                controller: controller,
                copyable: false,
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => Get.toNamed(
                    Routes.ADMIN_PARTNER_STATEMENT,
                    arguments: {
                      'partnerId': partner.partnerId,
                      'title': partner.title,
                    },
                  ),
                  icon: const Icon(Icons.receipt_long_outlined, size: 18),
                  label: const Text(AdminStrings.payoutHistory),
                ),
              ),
            ],
            if (partner.dueNow > 0) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AdminPalette.green,
                  ),
                  onPressed:
                      busy || account?.isVerified != true || !partner.canSettle
                      ? null
                      : () => controller.recordTransfer(partner),
                  child: busy
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AdminPalette.white,
                          ),
                        )
                      : Text(
                          partner.gst == null
                              ? 'Waiting for GST details from the partner'
                              : account?.isVerified != true
                              ? AdminStrings.waitingForAccount
                              : AdminStrings.recordTransfer(
                                  formatRupees(partner.dueNow),
                                ),
                        ),
                ),
              ),
            ],
          ],
        );
      }),
    );
  }
}

/// One account to check: the details to send ₹1 to, and Verify / Reject.
class _AccountReviewCard extends StatelessWidget {
  const _AccountReviewCard({required this.row, required this.controller});

  final AdminPayoutAccountReview row;
  final AdminPayoutsController controller;

  @override
  Widget build(BuildContext context) {
    final account = row.account;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AdminPalette.white,
        borderRadius: BorderRadius.circular(AdminSizes.sheetRadius),
        boxShadow: const [BoxShadow(color: Color(0x1A000000), blurRadius: 24)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(row.title, style: AdminStyle.cardTitle),
          const SizedBox(height: 10),
          _CopyLine(
            label: AdminStrings.nameOnApplication,
            value: row.contactName,
            controller: controller,
            copyable: false,
          ),
          _CopyLine(
            label: AdminStrings.accountHolder,
            value: account.accountHolderName,
            controller: controller,
          ),
          if (account.isUpi)
            _CopyLine(
              label: AdminStrings.upiId,
              value: account.upiId,
              controller: controller,
            )
          else ...[
            _CopyLine(
              label: AdminStrings.accountNumber,
              value: account.accountNumber,
              controller: controller,
            ),
            _CopyLine(
              label: AdminStrings.ifsc,
              value: account.ifsc,
              controller: controller,
            ),
            _CopyLine(
              label: AdminStrings.bankName,
              value: account.bankName,
              controller: controller,
              copyable: false,
            ),
          ],
          _CopyLine(
            label: AdminStrings.contact,
            value: [
              row.phone,
              row.email,
            ].where((part) => part.isNotEmpty).join(' · '),
            controller: controller,
            copyable: false,
          ),
          const SizedBox(height: 8),
          Obx(() {
            final busy = controller.busyId.value == row.partnerId;
            return Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: busy
                        ? null
                        : () => controller.rejectAccount(row),
                    child: const Text(AdminStrings.reject),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: AdminPalette.green,
                    ),
                    onPressed: busy
                        ? null
                        : () => controller.verifyAccount(row),
                    child: const Text(AdminStrings.verify),
                  ),
                ),
              ],
            );
          }),
        ],
      ),
    );
  }
}

/// A labelled detail with a copy button, for typing into the bank app.
class _CopyLine extends StatelessWidget {
  const _CopyLine({
    required this.label,
    required this.value,
    required this.controller,
    this.copyable = true,
  });

  final String label;
  final String value;
  final AdminPayoutsController controller;
  final bool copyable;

  @override
  Widget build(BuildContext context) {
    if (value.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: AdminStyle.cardMeta),
                const SizedBox(height: 2),
                Text(value, style: AdminStyle.cardOwner),
              ],
            ),
          ),
          if (copyable)
            IconButton(
              tooltip: AdminStrings.copy,
              icon: const Icon(Icons.copy, size: 18),
              onPressed: () => controller.copy(label, value),
            ),
        ],
      ),
    );
  }
}

/// Automatic payouts: on or off, and the latest transfers through Cashfree.
class _TransfersSection extends StatelessWidget {
  const _TransfersSection({required this.controller});

  final AdminPayoutsController controller;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final enabled = controller.autoEnabled.value;
      final transfers = controller.transfers.toList();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  AdminStrings.autoPayouts,
                  style: AdminStyle.cardTitle,
                ),
              ),
              _StatusPill(
                label: enabled
                    ? AdminStrings.autoPayoutsOn
                    : AdminStrings.autoPayoutsOff,
                color: enabled ? AdminPalette.trend : AdminPalette.muted,
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (!enabled) ...[
            const Text(
              AdminStrings.autoPayoutsOffHint,
              style: AdminStyle.cardMeta,
            ),
            const SizedBox(height: 12),
          ],
          if (transfers.isEmpty)
            const Text(AdminStrings.noTransfersYet, style: AdminStyle.cardMeta)
          else
            for (final transfer in transfers) ...[
              _TransferCard(
                transfer: transfer,
                onTap: () => controller.openPartner(transfer),
              ),
              const SizedBox(height: AdminSizes.listGap),
            ],
        ],
      );
    });
  }
}

class _TransferCard extends StatelessWidget {
  const _TransferCard({required this.transfer, required this.onTap});

  final PayoutTransfer transfer;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = switch (transfer.status) {
      'success' => AdminPalette.trend,
      'processing' => AdminPalette.stageAdvance,
      _ => AdminPalette.trendDown,
    };
    final when = transfer.completedAt ?? transfer.createdAt;
    final detail = [
      transfer.destinationLabel,
      if (when != null) _stamp(when),
      if (transfer.utr.isNotEmpty) 'UTR ${transfer.utr}',
    ].join(' · ');
    final problem = transfer.isSuccess || transfer.isProcessing
        ? ''
        : [
            transfer.code,
            transfer.description,
          ].where((s) => s.isNotEmpty).join(': ');

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AdminCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    transfer.partnerName.isEmpty
                        ? 'Partner'
                        : transfer.partnerName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AdminStyle.cardTitle,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  formatRupees(transfer.amount),
                  style: AdminStyle.cardCategory,
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                _StatusPill(label: transfer.statusLabel, color: color),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    detail,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AdminStyle.cardMeta,
                  ),
                ),
              ],
            ),
            if (problem.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                problem,
                style: AdminStyle.cardMeta.copyWith(
                  color: AdminPalette.trendDown,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  static String _stamp(DateTime at) {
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
    final hour = at.hour % 12 == 0 ? 12 : at.hour % 12;
    final minute = at.minute.toString().padLeft(2, '0');
    return '${at.day} ${months[at.month - 1]}, $hour:$minute '
        '${at.hour < 12 ? 'am' : 'pm'}';
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
