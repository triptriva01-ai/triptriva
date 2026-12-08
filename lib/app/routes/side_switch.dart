import 'package:get/get.dart';

import '../data/providers/token_store.dart';
import '../data/services/app_mode.dart';
import '../data/services/auth_service.dart';
import '../data/services/partner_service.dart';
import 'admin_guard.dart';
import 'app_pages.dart';

/// Moves to the other side of the app: traveller ⇄ partner.
///
/// Traveller and partner accounts are kept apart, so switching never carries
/// the current session across. It signs out here (and on the server), then
/// opens the login page already set to [side], where the person signs in with
/// the account they use on that side. The app reopens on [side] from then on.
Future<void> switchSideToSignIn(AppSide side) async {
  try {
    // Revokes the refresh token and unhooks this phone's push token.
    await Get.find<AuthService>().logout();
  } catch (error) {
    // Signed out on this phone regardless of the server's answer.
    Get.log('Logout while switching side failed: $error');
  }
  await Get.find<TokenStore>().clear();
  AdminSession.clear();
  if (Get.isRegistered<PartnerService>()) {
    Get.find<PartnerService>().clearCache();
  }

  await AppMode.set(side);
  await Get.offAllNamed(Routes.SIGN_IN);
}
