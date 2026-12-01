import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../data/models/admin_models.dart';
import '../../../data/models/payout.dart' show formatRupees;
import '../constants/admin_constants.dart';
import '../controllers/admin_refunds_controller.dart';
import '../widgets/admin_shell.dart';

/// Admin — refunds owed to guests.
class AdminRefundsView extends GetView<AdminRefundsController> {
  const AdminRefundsView({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => AdminShell(
        title: AdminStrings.refunds,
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
                if (controller.isLoading.value) {
                  return const Center(child: CircularProgressIndicator());
                }
                final items = controller.refunds.toList();
                if (items.isEmpty) {
                  final error = controller.errorMessage.value;
                  return Text(
                    error.isNotEmpty ? error : AdminStrings.refundsEmpty,
                    style: AdminStyle.cardMeta,
                  );
                }
                return Column(
                  children: [
                    for (final refund in items) ...[
                      _RefundCard(refund: refund, controller: controller),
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

class _RefundCard extends StatelessWidget {
  const _RefundCard({required this.refund, required this.controller});

  final PendingRefund refund;
  final AdminRefundsController controller;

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
    Widget line(String label, String value, {bool copy = false}) {
      if (value.isEmpty) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Row(
          children: [
            SizedBox(
              width: 110,
              child: Text(label, style: AdminStyle.cardMeta),
            ),
            Expanded(child: Text(value, style: AdminStyle.cardOwner)),
            if (copy)
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.copy, size: 16),
                onPressed: () => Clipboard.setData(ClipboardData(text: value)),
              ),
          ],
        ),
      );
    }

    return AdminCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            formatRupees(refund.refundAmount),
            style: AdminStyle.cardTitle.copyWith(fontSize: 20),
          ),
          Text(
            '${AdminStrings.refundsOwedTo} '
            '${refund.guestName.isEmpty ? 'the guest' : refund.guestName}',
            style: AdminStyle.cardMeta,
          ),
          const SizedBox(height: 10),
          line('Listing', refund.listingTitle),
          line('Trip date', _day(refund.bookingDate)),
          line('Cancelled', _day(refund.cancelledAt)),
          line('Guest paid', formatRupees(refund.amountPaid)),
          // New payments don't record a method (chosen in Razorpay's sheet);
          // the Payment ID finds it in the Razorpay dashboard.
          line(
            'Paid with',
            refund.paymentMethod.isEmpty
                ? 'Razorpay'
                : refund.paymentMethod.toUpperCase(),
          ),
          line('Payment ID', refund.paymentReference, copy: true),
          line('Email', refund.guestEmail, copy: true),
          line('Phone', refund.guestPhone, copy: true),
          const SizedBox(height: 10),
          Obx(() {
            final busy = controller.busyId.value == refund.bookingId;
            return Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (refund.paidOnline)
                  FilledButton(
                    onPressed: busy
                        ? null
                        : () => controller.refundViaRazorpay(refund),
                    child: const Text(AdminStrings.refundViaRazorpay),
                  ),
                OutlinedButton(
                  onPressed: busy
                      ? null
                      : () => controller.recordBankRefund(refund),
                  child: const Text(AdminStrings.refundRecordBank),
                ),
              ],
            );
          }),
        ],
      ),
    );
  }
}
