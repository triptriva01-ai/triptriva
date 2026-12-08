import 'package:get/get.dart';

import '../../../data/providers/api_exception.dart';
import '../../../data/providers/token_store.dart';
import '../../../data/services/app_mode.dart';
import '../../../data/services/auth_service.dart';
import '../../../data/services/partner_service.dart';
import '../../../routes/admin_guard.dart';
import '../../../routes/app_pages.dart';
import '../../../routes/side_switch.dart';

/// Where the account stands as a partner, from `GET /api/partners/me`.
enum PartnerStanding { checking, none, pending, rejected, offline }

/// First screen of the partner app for an account that isn't an approved
/// partner yet: list a business, wait for review, or go to the dashboard
/// as soon as the server says it's approved.
class PartnerStartController extends GetxController {
  final PartnerService _partnerService = Get.find<PartnerService>();
  final AuthService _authService = Get.find<AuthService>();

  final standing = PartnerStanding.checking.obs;
  final rejectionReason = ''.obs;

  @override
  void onReady() {
    super.onReady();
    check();
  }

  Future<void> check() async {
    standing.value = PartnerStanding.checking;
    try {
      final me = await _partnerService.getProfile();
      if (me['isPartner'] == true) {
        // Approved since the app last looked: refresh the cached account so
        // the rest of the partner app (and the next launch) knows it.
        // A first-time partner verifies a bank account before the dashboard.
        final user = await AdminSession.refresh();
        await Get.offAllNamed(
          user?.isPartner == true
              ? AdminSession.partnerLandingRoute()
              : Routes.PARTNER_DASHBOARD,
        );
        return;
      }
      rejectionReason.value = '${me['rejectionReason'] ?? ''}'.trim();
      standing.value = switch ('${me['applicationStatus'] ?? 'none'}') {
        'pending' => PartnerStanding.pending,
        'rejected' => PartnerStanding.rejected,
        _ => PartnerStanding.none,
      };
    } on ApiException catch (error) {
      Get.log('Partner status check failed: $error');
      standing.value = PartnerStanding.offline;
    }
  }

  /// The listing wizard; submitting it is the partner application.
  Future<void> listBusiness() async {
    await Get.toNamed(Routes.PARTNER_ONBOARDING);
    await check();
  }

  /// To the traveller login (traveller and partner accounts are separate).
  Future<void> switchToTraveller() => switchSideToSignIn(AppSide.traveller);

  Future<void> logout() async {
    try {
      await _authService.logout();
    } on ApiException catch (error) {
      // Signed out on this phone regardless of the server's answer.
      Get.log('Logout request failed: $error');
      await Get.find<TokenStore>().clear();
      AdminSession.clear();
    }
    _partnerService.clearCache();
    await Get.offAllNamed(Routes.SIGN_IN);
  }
}
