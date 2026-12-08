import 'package:get/get.dart';

import '../../../data/models/payout.dart';
import '../../../data/providers/api_exception.dart';
import '../../../data/providers/token_store.dart';
import '../../../data/services/app_mode.dart';
import '../../../data/services/auth_service.dart';
import '../../../data/services/partner_service.dart';
import '../../../routes/admin_guard.dart';
import '../../../routes/app_pages.dart';
import '../../../routes/side_switch.dart';
import '../../partner_payouts/controllers/partner_payouts_controller.dart';
import '../../partner_payouts/widgets/payout_account_form.dart';

/// First sign-in as an approved partner: they add where their earnings go
/// before the dashboard opens. It is verified with a Cashfree ₹1 penny drop
/// as it is saved (or by the team when that's off); payouts wait for that.
///
/// The form, IFSC lookup and save are the Payouts screen's; this only decides
/// what happens once the account is saved.
class PartnerBankVerifyController extends PartnerPayoutsController {
  @override
  Future<void> load() async {
    await super.load();
    // Saved on another phone, or the cached flag was stale.
    final saved = account;
    if (saved != null && (saved.isVerified || saved.isPending)) {
      await _finish(saved);
    }
  }

  /// Verified, or waiting for TripTriva to check it: either way the
  /// dashboard opens. Payouts start once it is verified.
  @override
  Future<void> onAccountSaved(PayoutAccount saved) => _finish(saved);

  /// Asks again about an account that is waiting.
  Future<void> checkAgain() async {
    final latest = await checkVerification();
    if (latest != null && (latest.isVerified || latest.isPending)) {
      await _finish(latest);
    }
  }

  Future<void> _finish(PayoutAccount saved) async {
    AdminSession.payoutAccountVerified();
    await Get.offAllNamed(Routes.PARTNER_DASHBOARD);
    Get.snackbar(
      saved.isVerified ? 'Bank account verified' : 'Bank account saved',
      saved.isVerified
          ? 'Your earnings will be sent to this account.'
          : PayoutAccountForm.pendingMessage,
      snackPosition: SnackPosition.BOTTOM,
    );
  }

  /// To the traveller login (traveller and partner accounts are separate).
  Future<void> switchToTraveller() => switchSideToSignIn(AppSide.traveller);

  Future<void> logout() async {
    try {
      await Get.find<AuthService>().logout();
    } on ApiException catch (error) {
      // Signed out on this phone regardless of the server's answer.
      Get.log('Logout request failed: $error');
      await Get.find<TokenStore>().clear();
      AdminSession.clear();
    }
    Get.find<PartnerService>().clearCache();
    await Get.offAllNamed(Routes.SIGN_IN);
  }
}
