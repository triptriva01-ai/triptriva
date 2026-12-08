import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../data/models/payout.dart';
import '../../../data/providers/api_exception.dart';
import '../../../routes/app_pages.dart';
import '../constants/admin_constants.dart';
import '../widgets/admin_nav.dart';
import 'admin_controller.dart';
import '../../../widgets/text_input_dialog.dart';

/// Admin — what each partner is owed, and recording the transfers made.
///
/// Money moves outside the app: the admin sends the "due now" amount from
/// the bank to the partner's account, then records the transfer reference
/// (UTR) here, which marks those payouts paid and tells the partner.
class AdminPayoutsController extends AdminBaseController {
  @override
  int get tabIndex => AdminNav.payment;

  final partners = <AdminPartnerPayout>[].obs;

  /// Payout accounts waiting for the team to check them.
  final accountsToVerify = <AdminPayoutAccountReview>[].obs;
  final isLoading = false.obs;

  /// Automatic payouts through Cashfree: switched on (with keys) on the server.
  final autoEnabled = false.obs;

  /// The latest automatic transfers, newest first.
  final transfers = <PayoutTransfer>[].obs;

  /// The partner whose transfer is being recorded.
  final busyId = ''.obs;

  /// The row showing its account details.
  final expandedId = ''.obs;

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    isLoading.value = true;
    errorMessage.value = '';
    try {
      final results = await Future.wait([
        adminService.getPayouts(),
        adminService.getPendingPayoutAccounts(),
      ]);
      final data = results[0];
      final pending = results[1];
      accountsToVerify.assignAll(
        pending is List
            ? pending.whereType<Map>().map(
                (e) => AdminPayoutAccountReview.fromJson(e.cast()),
              )
            : const <AdminPayoutAccountReview>[],
      );
      partners.assignAll(
        data is List
            ? data.whereType<Map>().map(
                (e) => AdminPartnerPayout.fromJson(e.cast()),
              )
            : const <AdminPartnerPayout>[],
      );
    } on ApiException catch (error) {
      Get.log('Payouts load failed: $error');
      showError(error);
    } finally {
      isLoading.value = false;
    }
    await _loadTransfers();
  }

  /// Separate from [load] so a problem here never hides who is owed what.
  Future<void> _loadTransfers() async {
    try {
      final data = await adminService.getPayoutTransfers();
      if (data is! Map) return;
      autoEnabled.value = data['enabled'] == true;
      final items = data['transfers'];
      transfers.assignAll(
        items is List
            ? items.whereType<Map>().map(
                (e) => PayoutTransfer.fromJson(e.cast()),
              )
            : const <PayoutTransfer>[],
      );
    } on ApiException catch (error) {
      Get.log('Payout transfers load failed: $error');
    }
  }

  void openPartner(PayoutTransfer transfer) => Get.toNamed(
    Routes.ADMIN_PARTNER_STATEMENT,
    arguments: {'partnerId': transfer.partnerId, 'title': transfer.partnerName},
  );

  void toggle(AdminPartnerPayout partner) => expandedId.value =
      expandedId.value == partner.partnerId ? '' : partner.partnerId;

  Future<void> copy(String label, String value) async {
    await Clipboard.setData(ClipboardData(text: value));
    _snack(AdminStrings.copiedTitle, '$label copied');
  }

  Future<void> recordTransfer(AdminPartnerPayout partner) async {
    if (busyId.value.isNotEmpty || !partner.canSettle) return;

    final reference = await _askReference(partner);
    if (reference == null) return;

    busyId.value = partner.partnerId;
    try {
      await adminService.settlePayout(
        partner.partnerId,
        reference: reference,
        amount: partner.dueNow,
      );
      _snack(
        AdminStrings.doneTitle,
        AdminStrings.payoutRecorded(
          formatRupees(partner.dueNow),
          partner.title,
        ),
      );
      await load();
    } on ApiException catch (error) {
      // 409: the amount changed (a booking was cancelled or a payout fell
      // due) — reload so the admin sees the current figure.
      _snack(AdminStrings.errorTitle, error.message);
      if (error.statusCode == 409) await load();
    } finally {
      busyId.value = '';
    }
  }

  /// After the ₹1 test deposit: the name the bank showed (optional), then
  /// the account is marked verified and the partner told.
  Future<void> verifyAccount(AdminPayoutAccountReview row) async {
    if (busyId.value.isNotEmpty) return;
    final name = await TextInputDialog.show(
      title: AdminStrings.verifyAccountTitle,
      message: AdminStrings.verifyAccountBody(row.contactName, row.title),
      labelText: AdminStrings.nameShownByBank,
      initialText: row.account.accountHolderName,
      maxLength: 100,
      textCapitalization: TextCapitalization.characters,
      confirmLabel: AdminStrings.markVerified,
      cancelLabel: AdminStrings.cancel,
    );
    if (name == null) return;
    await _review(row, approve: true, registeredName: name.trim());
  }

  /// Turns the account down; the partner sees [reason] and adds it again.
  Future<void> rejectAccount(AdminPayoutAccountReview row) async {
    if (busyId.value.isNotEmpty) return;
    final reason = await TextInputDialog.show(
      title: AdminStrings.rejectAccountTitle,
      message: AdminStrings.rejectAccountBody,
      labelText: AdminStrings.rejectReason,
      maxLength: 200,
      maxLines: 3,
      textCapitalization: TextCapitalization.sentences,
      confirmLabel: AdminStrings.reject,
      cancelLabel: AdminStrings.cancel,
      validator: (value) =>
          value.trim().length < 5 ? AdminStrings.rejectReasonRequired : null,
    );
    if (reason == null) return;
    await _review(row, approve: false, reason: reason.trim());
  }

  Future<void> _review(
    AdminPayoutAccountReview row, {
    required bool approve,
    String? registeredName,
    String? reason,
  }) async {
    busyId.value = row.partnerId;
    try {
      await adminService.reviewPayoutAccount(
        row.partnerId,
        reference: row.account.verificationReference,
        approve: approve,
        registeredName: registeredName,
        reason: reason,
      );
      _snack(
        AdminStrings.doneTitle,
        approve
            ? AdminStrings.accountVerified(row.title)
            : AdminStrings.accountRejected(row.title),
      );
    } on ApiException catch (error) {
      _snack(AdminStrings.errorTitle, error.message);
    } finally {
      busyId.value = '';
    }
    await load();
  }

  /// The UTR the admin got from the bank; null if they backed out.
  Future<String?> _askReference(AdminPartnerPayout partner) =>
      TextInputDialog.show(
        title: AdminStrings.recordTransferTitle,
        message: AdminStrings.recordTransferBody(
          formatRupees(partner.dueNow),
          partner.title,
        ),
        labelText: AdminStrings.transferReference,
        maxLength: 64,
        textCapitalization: TextCapitalization.characters,
        confirmLabel: AdminStrings.markPaid,
        cancelLabel: AdminStrings.cancel,
        validator: (value) =>
            value.length < 4 ? AdminStrings.transferReferenceRequired : null,
      );

  void _snack(String title, String message) => Get.snackbar(
    title,
    message,
    duration: AdminDurations.snackbar,
    snackPosition: SnackPosition.BOTTOM,
  );
}
