import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../data/models/admin_models.dart';
import '../../../data/models/payout.dart' show formatRupees;
import '../../../data/providers/api_exception.dart';
import '../../../widgets/text_input_dialog.dart';
import '../constants/admin_constants.dart';
import '../widgets/admin_nav.dart';
import 'admin_controller.dart';

/// Admin — refunds owed to guests that couldn't be paid automatically:
/// retry through Razorpay, or record one sent from the bank.
class AdminRefundsController extends AdminBaseController {
  @override
  int get tabIndex => AdminNav.payment;

  final refunds = <PendingRefund>[].obs;
  final isLoading = false.obs;
  final busyId = ''.obs;

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    isLoading.value = true;
    errorMessage.value = '';
    try {
      final data = await adminService.getPendingRefunds();
      refunds.assignAll(
        data is List
            ? data.whereType<Map>().map((e) => PendingRefund.fromJson(e.cast()))
            : const <PendingRefund>[],
      );
    } on ApiException catch (error) {
      showError(error);
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> refundViaRazorpay(PendingRefund refund) async {
    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        title: const Text(AdminStrings.refundConfirmTitle),
        content: Text(
          AdminStrings.refundConfirmBody(formatRupees(refund.refundAmount)),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text(AdminStrings.cancel),
          ),
          FilledButton(
            onPressed: () => Get.back(result: true),
            child: const Text(AdminStrings.refundViaRazorpay),
          ),
        ],
      ),
    );
    if (confirmed == true) await _settle(refund);
  }

  Future<void> recordBankRefund(PendingRefund refund) async {
    final reference = await TextInputDialog.show(
      title: AdminStrings.refundRecordTitle,
      message: AdminStrings.refundRecordBody(
        formatRupees(refund.refundAmount),
        refund.guestName.isEmpty ? 'the guest' : refund.guestName,
      ),
      labelText: AdminStrings.refundReference,
      maxLength: 64,
      textCapitalization: TextCapitalization.characters,
      confirmLabel: AdminStrings.refundRecord,
      cancelLabel: AdminStrings.cancel,
      validator: (value) =>
          value.length < 4 ? AdminStrings.transferReferenceRequired : null,
    );
    if (reference != null) await _settle(refund, manualReference: reference);
  }

  Future<void> _settle(PendingRefund refund, {String? manualReference}) async {
    if (busyId.value.isNotEmpty) return;
    busyId.value = refund.bookingId;
    try {
      await adminService.settleRefund(
        refund.bookingId,
        manualReference: manualReference,
      );
      refunds.removeWhere((r) => r.bookingId == refund.bookingId);
      _snack(AdminStrings.doneTitle, AdminStrings.refundDone);
    } on ApiException catch (error) {
      _snack(AdminStrings.errorTitle, error.message);
      if (error.statusCode == 409) await load();
    } finally {
      busyId.value = '';
    }
  }

  void _snack(String title, String message) => Get.snackbar(
    title,
    message,
    duration: AdminDurations.snackbar,
    snackPosition: SnackPosition.BOTTOM,
  );
}
