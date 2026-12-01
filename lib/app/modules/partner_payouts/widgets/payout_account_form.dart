import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../data/models/payout.dart';
import '../../../widgets/partner/partner_fields.dart';
import '../../../widgets/partner/partner_primary_button.dart';
import '../../../widgets/partner/partner_theme.dart';
import '../controllers/partner_payouts_controller.dart';

/// Where payouts go, with whether the bank has confirmed it.
class PayoutAccountCard extends StatelessWidget {
  const PayoutAccountCard({
    required this.account,
    required this.onEdit,
    this.onCheck,
    super.key,
  });

  final PayoutAccount? account;
  final VoidCallback onEdit;

  /// Shown while the bank hasn't answered: asks again.
  final VoidCallback? onCheck;

  @override
  Widget build(BuildContext context) {
    final account = this.account;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: PartnerDecoration.card(radius: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                account?.isUpi == true
                    ? Icons.qr_code_2
                    : Icons.account_balance_outlined,
                color: PartnerPalette.green,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      account == null
                          ? 'No account added'
                          : account.accountHolderName,
                      style: PartnerStyle.cardTitle,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      account == null
                          ? 'Add a bank account or UPI ID to get paid.'
                          : [
                              account.bankName,
                              account.summary,
                            ].where((part) => part.isNotEmpty).join(' · '),
                      style: PartnerStyle.cardMeta,
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: onEdit,
                child: Text(account == null ? 'Add' : 'Change'),
              ),
            ],
          ),
          if (account != null) ...[
            const SizedBox(height: 10),
            VerificationBadge(account: account),
            if (account.isPending && onCheck != null)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: onCheck,
                  child: const Text('Check again'),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

/// Verified / waiting for the bank / not verified.
class VerificationBadge extends StatelessWidget {
  const VerificationBadge({required this.account, super.key});

  final PayoutAccount account;

  @override
  Widget build(BuildContext context) {
    final (icon, color, label) = account.isVerified
        ? (
            Icons.verified,
            PartnerPalette.positive,
            account.registeredName.isEmpty
                ? 'Verified with your bank'
                : 'Verified · ${account.registeredName}',
          )
        : account.isPending
        ? (
            Icons.hourglass_top,
            PartnerPalette.mutedStrong,
            'Waiting for TripTriva to verify (usually 1 working day)',
          )
        : (
            Icons.error_outline,
            PartnerPalette.danger,
            'Not verified — add it again to verify',
          );
    return Row(
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

/// Bank account or UPI ID, checked with the bank when saved.
class PayoutAccountForm extends StatelessWidget {
  const PayoutAccountForm({
    required this.controller,
    this.canCancel = true,
    super.key,
  });

  final PartnerPayoutsController controller;

  /// False on the first-time verification screen: there's nothing to go back to.
  final bool canCancel;

  static const note =
      'Before we pay into it, the TripTriva team confirms the account by '
      'sending ₹1 to it, usually within 1 working day. The account must be in '
      "your name or your business's name, as on your partner application.";

  static const pendingMessage =
      "We'll confirm it with a ₹1 deposit, usually within 1 working day. "
      'Payouts start once it is verified.';

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final isUpi = controller.method.value == PayoutAccount.upi;
      final hasAccount = controller.account != null;
      final saving = controller.isSaving.value;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(
                value: PayoutAccount.bank,
                label: Text('Bank account'),
                icon: Icon(Icons.account_balance_outlined),
              ),
              ButtonSegment(
                value: PayoutAccount.upi,
                label: Text('UPI'),
                icon: Icon(Icons.qr_code_2),
              ),
            ],
            selected: {controller.method.value},
            onSelectionChanged: saving
                ? null
                : (value) => controller.selectMethod(value.first),
          ),
          const SizedBox(height: 14),
          PartnerTextField(
            hint: 'Account holder name',
            label: 'Account holder name',
            controller: controller.holderName,
            keyboardType: TextInputType.name,
          ),
          const SizedBox(height: 12),
          if (isUpi)
            PartnerTextField(
              hint: 'UPI ID (name@bank)',
              label: 'UPI ID',
              controller: controller.upiId,
              keyboardType: TextInputType.emailAddress,
            )
          else ...[
            PartnerTextField(
              hint: 'Account number',
              label: 'Account number',
              controller: controller.accountNumber,
              keyboardType: TextInputType.number,
              maxLength: 18,
            ),
            const SizedBox(height: 12),
            PartnerTextField(
              hint: 'Re-enter account number',
              label: 'Confirm account number',
              controller: controller.confirmAccountNumber,
              keyboardType: TextInputType.number,
              maxLength: 18,
            ),
            const SizedBox(height: 12),
            PartnerTextField(
              hint: 'IFSC (e.g. SBIN0001234)',
              label: 'IFSC',
              controller: controller.ifsc,
              maxLength: 11,
            ),
            if (controller.bankLookup.value.isNotEmpty) ...[
              const SizedBox(height: 6),
              Row(
                children: [
                  Icon(
                    controller.bankLookupFailed.value
                        ? Icons.error_outline
                        : Icons.account_balance,
                    size: 16,
                    color: controller.bankLookupFailed.value
                        ? PartnerPalette.danger
                        : PartnerPalette.green,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      controller.bankLookup.value,
                      style: TextStyle(
                        color: controller.bankLookupFailed.value
                            ? PartnerPalette.danger
                            : PartnerPalette.bodyDark,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
          const SizedBox(height: 12),
          const Text(note, style: PartnerStyle.cardMeta),
          if (controller.formError.value.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              controller.formError.value,
              style: const TextStyle(
                color: PartnerPalette.danger,
                fontSize: 13,
              ),
            ),
          ],
          const SizedBox(height: 18),
          PartnerPrimaryButton(
            label: saving ? 'Saving…' : 'Save account',
            onPressed: saving ? null : controller.saveAccount,
            expand: true,
            height: 52,
          ),
          if (hasAccount && canCancel)
            TextButton(
              onPressed: saving ? null : controller.cancelEditing,
              child: const Text('Cancel'),
            ),
        ],
      );
    });
  }
}
