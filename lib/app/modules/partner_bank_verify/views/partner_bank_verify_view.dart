import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../widgets/partner/partner_primary_button.dart';
import '../../../widgets/partner/partner_theme.dart';
import '../../../widgets/partner/partner_wordmark.dart';
import '../../partner_payouts/widgets/payout_account_form.dart';
import '../controllers/partner_bank_verify_controller.dart';

/// "Verify your bank account" — required once, before the partner dashboard.
class PartnerBankVerifyView extends GetView<PartnerBankVerifyController> {
  const PartnerBankVerifyView({super.key});

  static const title = 'Verify your bank account';
  static const intro =
      'One last step before your dashboard. Tell us where to send your '
      'earnings — we confirm the account with your bank so your money only '
      'ever goes to you.';

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // Nowhere to go back to: the dashboard opens once this is done.
      canPop: false,
      child: Scaffold(
        backgroundColor: PartnerPalette.white,
        body: SafeArea(
          child: RefreshIndicator(
            onRefresh: controller.load,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(
                PartnerSizes.pagePadding,
                24,
                PartnerSizes.pagePadding,
                32,
              ),
              children: [
                const Center(child: PartnerWordmark(fontSize: 28)),
                const SizedBox(height: 28),
                const Icon(
                  Icons.verified_user_outlined,
                  size: 44,
                  color: PartnerPalette.green,
                ),
                const SizedBox(height: 12),
                const Text(
                  title,
                  textAlign: TextAlign.center,
                  style: PartnerStyle.sectionTitle,
                ),
                const SizedBox(height: 8),
                const Text(
                  intro,
                  textAlign: TextAlign.center,
                  style: PartnerStyle.cardMeta,
                ),
                const SizedBox(height: 24),
                Obx(() => _body()),
                const SizedBox(height: 28),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    TextButton(
                      onPressed: controller.switchToTraveller,
                      child: const Text('Switch to traveller'),
                    ),
                    const Text('·', style: PartnerStyle.cardMeta),
                    TextButton(
                      onPressed: controller.logout,
                      child: const Text('Log out'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _body() {
    final summary = controller.summary.value;
    if (summary == null) {
      if (controller.isLoading.value) {
        return const Padding(
          padding: EdgeInsets.symmetric(vertical: 40),
          child: Center(child: CircularProgressIndicator()),
        );
      }
      return Column(
        children: [
          Text(
            controller.errorMessage.value,
            textAlign: TextAlign.center,
            style: PartnerStyle.emptyMessage,
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: controller.load,
            child: const Text('Try again'),
          ),
        ],
      );
    }

    if (controller.isEditingAccount.value) {
      return PayoutAccountForm(controller: controller, canCancel: false);
    }

    // Saved, and the bank hasn't answered yet.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PayoutAccountCard(
          account: summary.account,
          onEdit: controller.startEditing,
        ),
        const SizedBox(height: 12),
        const Text(
          'Your bank usually answers within a few minutes. You can check '
          'again, or use a different account.',
          textAlign: TextAlign.center,
          style: PartnerStyle.cardMeta,
        ),
        const SizedBox(height: 16),
        PartnerPrimaryButton(
          label: controller.isChecking.value ? 'Checking…' : 'Check again',
          onPressed: controller.isChecking.value ? null : controller.checkAgain,
          expand: true,
          height: 52,
        ),
      ],
    );
  }
}
