import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../../../data/models/gst.dart';
import '../../../data/models/payout.dart';
import '../../../data/providers/api_exception.dart';
import '../../../data/services/partner_service.dart';
import '../../../routes/admin_guard.dart';
import '../widgets/payout_account_form.dart';
import '../../../utils/dispose_later.dart';

/// Partner — what TripTriva owes them, how it is worked out, and where it is
/// sent. Backed by `/api/partners/me/payouts` and `/me/payout-account`.
///
/// Saving an account checks it with the bank (Razorpay): it must be open and
/// in the partner's or their business's name. A slow bank leaves it
/// "pending"; [checkVerification] asks again.
class PartnerPayoutsController extends GetxController {
  final PartnerService _partnerService = Get.find<PartnerService>();

  final summary = Rxn<PayoutSummary>();
  final isLoading = false.obs;
  final errorMessage = ''.obs;

  // ── Payout account form ──
  final isEditingAccount = false.obs;
  final isSaving = false.obs;
  final isChecking = false.obs;
  final method = PayoutAccount.bank.obs;
  final formError = ''.obs;

  /// The bank and branch for the IFSC typed, or why there's none.
  final bankLookup = ''.obs;
  final bankLookupFailed = false.obs;

  final holderName = TextEditingController();
  final accountNumber = TextEditingController();
  final confirmAccountNumber = TextEditingController();
  final ifsc = TextEditingController();
  final upiId = TextEditingController();

  // ── GST details ("Are you registered under GST?") ──
  final isEditingGst = false.obs;
  final isSavingGst = false.obs;
  final gstRegistered = RxnBool();
  final gstin = TextEditingController();
  final gstStateCode = RxnString();
  final gstError = ''.obs;

  String _lookedUp = '';
  Timer? _lookupDelay;

  static final _ifscPattern = RegExp(r'^[A-Z]{4}0[A-Z0-9]{6}$');

  PayoutAccount? get account => summary.value?.account;

  @override
  void onInit() {
    super.onInit();
    ifsc.addListener(_onIfscChanged);
    load();
  }

  @override
  void onClose() {
    _lookupDelay?.cancel();
    disposeLater([
      holderName,
      accountNumber,
      confirmAccountNumber,
      ifsc,
      upiId,
      gstin,
    ]);
    super.onClose();
  }

  /// Opens the GST form, filled in with the current answer.
  void startEditingGst() {
    final current = summary.value?.gst;
    gstRegistered.value = current?.registered;
    gstin.text = current?.gstin ?? '';
    gstStateCode.value = current?.stateCode.isNotEmpty == true
        ? current!.stateCode
        : null;
    gstError.value = '';
    isEditingGst.value = true;
  }

  void cancelEditingGst() {
    gstError.value = '';
    isEditingGst.value = false;
  }

  void setGstRegistered(bool value) {
    gstRegistered.value = value;
    gstError.value = '';
  }

  void setGstState(String? code) {
    gstStateCode.value = code;
    gstError.value = '';
  }

  void onGstinChanged() => gstError.value = '';

  Future<void> saveGst() async {
    final registered = gstRegistered.value;
    if (registered == null) {
      gstError.value = 'Choose Yes or No.';
      return;
    }
    final number = gstin.text.trim().toUpperCase();
    if (registered) {
      if (gstStateCode.value == null) {
        gstError.value = 'Choose the state your GST registration is in.';
        return;
      }
      final problem = gstinProblem(number, gstStateCode.value);
      if (problem != null) {
        gstError.value = problem;
        return;
      }
    }

    isSavingGst.value = true;
    gstError.value = '';
    try {
      await _partnerService.setGst(
        registered: registered,
        gstin: number,
        stateCode: gstStateCode.value,
      );
      isEditingGst.value = false;
      await load();
      Get.snackbar(
        'GST details saved',
        'This applies to bookings paid from now on.',
        snackPosition: SnackPosition.BOTTOM,
      );
    } on ApiException catch (error) {
      gstError.value = error.message;
    } finally {
      isSavingGst.value = false;
    }
  }

  Future<void> load() async {
    isLoading.value = true;
    errorMessage.value = '';
    try {
      final result = await _partnerService.getMyPayouts();
      summary.value = result;
      // No verified account yet: open the form straight away.
      final saved = result.account;
      if (saved == null || (!saved.isVerified && !saved.isPending)) {
        startEditing();
      }
      // Payouts wait for the GST answer: ask straight away.
      if (result.gst == null && !isEditingGst.value) startEditingGst();
    } on ApiException catch (error) {
      errorMessage.value = error.statusCode == 403
          ? 'Payouts open once your partner account is approved.'
          : error.message;
    } finally {
      isLoading.value = false;
    }
  }

  void startEditing() {
    final saved = account;
    method.value = saved?.method.isNotEmpty == true
        ? saved!.method
        : PayoutAccount.bank;
    holderName.text = saved?.accountHolderName ?? '';
    // The stored number comes back masked: it must be typed again to change.
    accountNumber.clear();
    confirmAccountNumber.clear();
    ifsc.text = saved?.ifsc ?? '';
    upiId.text = saved?.upiId ?? '';
    formError.value = '';
    isEditingAccount.value = true;
  }

  void cancelEditing() {
    formError.value = '';
    isEditingAccount.value = false;
  }

  void selectMethod(String value) {
    method.value = value;
    formError.value = '';
  }

  /// Shows the bank as soon as a complete IFSC is typed.
  void _onIfscChanged() {
    final code = ifsc.text.trim().toUpperCase();
    if (code == _lookedUp) return;
    _lookedUp = code;
    _lookupDelay?.cancel();
    bankLookup.value = '';
    bankLookupFailed.value = false;
    if (!_ifscPattern.hasMatch(code)) return;
    _lookupDelay = Timer(const Duration(milliseconds: 400), () async {
      try {
        final branch = await _partnerService.lookupIfsc(code);
        if (_lookedUp != code) return;
        bankLookupFailed.value = branch == null;
        bankLookup.value = branch ?? 'No bank branch has this IFSC.';
      } on ApiException {
        // Only a hint; saving checks the IFSC again.
      }
    });
  }

  Future<void> saveAccount() async {
    final problem = _validate();
    if (problem != null) {
      formError.value = problem;
      return;
    }

    isSaving.value = true;
    formError.value = '';
    try {
      final isUpi = method.value == PayoutAccount.upi;
      final saved = await _partnerService.setPayoutAccount(
        PayoutAccount(
          method: method.value,
          accountHolderName: holderName.text.trim(),
          accountNumber: isUpi ? '' : _digits(accountNumber.text),
          ifsc: isUpi ? '' : ifsc.text.trim().toUpperCase(),
          upiId: isUpi ? upiId.text.trim().toLowerCase() : '',
        ),
      );
      isEditingAccount.value = false;
      await onAccountSaved(saved);
    } on ApiException catch (error) {
      formError.value = error.message;
    } finally {
      isSaving.value = false;
    }
  }

  /// The account was accepted (verified, or waiting for the bank).
  @protected
  Future<void> onAccountSaved(PayoutAccount saved) async {
    if (saved.isVerified) AdminSession.payoutAccountVerified();
    await load();
    Get.snackbar(
      saved.isVerified ? 'Bank account verified' : 'Bank account saved',
      saved.isVerified
          ? 'Your payouts will be sent here.'
          : PayoutAccountForm.pendingMessage,
      snackPosition: SnackPosition.BOTTOM,
    );
  }

  /// Asks the server again about an account the bank hadn't answered for.
  Future<PayoutAccount?> checkVerification() async {
    isChecking.value = true;
    try {
      final latest = await _partnerService.getPayoutAccount();
      if (latest?.isVerified == true) AdminSession.payoutAccountVerified();
      if (latest == null || (!latest.isVerified && !latest.isPending)) {
        formError.value =
            "Your bank couldn't verify that account. Please check the details "
            'and try again.';
      }
      await load();
      return latest;
    } on ApiException catch (error) {
      Get.snackbar(
        'Could not check',
        error.message,
        snackPosition: SnackPosition.BOTTOM,
      );
      return account;
    } finally {
      isChecking.value = false;
    }
  }

  /// Mirrors the server's checks so mistakes show before saving.
  String? _validate() {
    if (holderName.text.trim().length < 2) {
      return "Enter the account holder's name as the bank has it.";
    }
    if (method.value == PayoutAccount.upi) {
      final upi = upiId.text.trim().toLowerCase();
      if (!RegExp(r'^[a-z0-9.\-_]{2,256}@[a-z][a-z0-9]{1,63}$').hasMatch(upi)) {
        return 'Enter a valid UPI ID, like name@bank.';
      }
      return null;
    }
    final number = _digits(accountNumber.text);
    if (!RegExp(r'^\d{9,18}$').hasMatch(number)) {
      return 'Enter a 9–18 digit account number.';
    }
    if (number != _digits(confirmAccountNumber.text)) {
      return "The account numbers don't match.";
    }
    if (!_ifscPattern.hasMatch(ifsc.text.trim().toUpperCase())) {
      return 'Enter a valid IFSC, like SBIN0001234.';
    }
    if (bankLookupFailed.value) {
      return 'No bank branch has this IFSC. Check it on your cheque book or '
          'passbook.';
    }
    return null;
  }

  static String _digits(String value) => value.replaceAll(RegExp(r'\s'), '');

  void goBack() => Get.back();
}
