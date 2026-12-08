import 'package:get/get.dart';

import '../../../data/constants/api_endpoints.dart';
import '../../../data/models/user.dart';
import '../../../data/providers/api_exception.dart';
import '../../../data/providers/token_store.dart';
import '../../../data/services/app_mode.dart';
import '../../../data/services/auth_service.dart';
import '../../../data/services/partner_service.dart';
import '../../../routes/app_pages.dart';
import '../../../routes/side_switch.dart';
import '../../account_settings/constants/account_settings_constants.dart';

/// Partner-side Page 06 — Profile.
class PartnerProfileController extends GetxController {
  final PartnerService _partnerService = Get.find<PartnerService>();
  final AuthService _authService = Get.find<AuthService>();
  final TokenStore _tokenStore = Get.find<TokenStore>();

  final name = ''.obs;
  final phone = ''.obs;
  final avatarUrl = ''.obs;
  final isLoading = false.obs;

  @override
  void onInit() {
    super.onInit();
    // Offline, the account last seen stands in until the server answers.
    final cached = _authService.cachedUser;
    if (cached != null) {
      name.value = cached.name;
      phone.value = cached.phone.isNotEmpty ? cached.phone : cached.email;
      avatarUrl.value = cached.avatarUrl ?? '';
    }
    loadProfile();
  }

  /// FR-01 — profile picture and name loaded from the partner profile API.
  Future<void> loadProfile() async {
    isLoading.value = true;
    try {
      final data = await _partnerService.getProfile();
      final user = data['user'];
      if (user is Map) {
        name.value = _readString(user, 'name') ?? name.value;
        // OTP-by-email and Google accounts may have no phone; show the email.
        phone.value =
            _readString(user, 'phone') ?? _readString(user, 'email') ?? '';
        avatarUrl.value = ApiConfig.mediaUrl(
          _readString(user, 'avatarUrl') ?? avatarUrl.value,
        );
      }
    } on ApiException catch (error) {
      Get.log('Partner profile load failed: $error');
    } finally {
      isLoading.value = false;
    }
  }

  String? _readString(Map<dynamic, dynamic> source, String key) {
    final value = source[key];
    if (value is String && value.trim().isNotEmpty) {
      return value.trim();
    }
    return null;
  }

  void goBack() => Get.back();

  /// FR-02 — "Back to triptriva": the traveller app, through its own login
  /// (traveller and partner accounts are separate).
  Future<void> backToTripTrivia() => switchSideToSignIn(AppSide.traveller);

  /// The same Edit profile page travellers use; refreshes this screen after.
  Future<void> openEditProfile() async {
    final updated = await Get.toNamed(Routes.EDIT_PROFILE);
    if (updated is User) {
      name.value = updated.name;
      phone.value = updated.phone.isNotEmpty ? updated.phone : updated.email;
      avatarUrl.value = ApiConfig.mediaUrl(updated.avatarUrl ?? '');
      _partnerService.clearCache();
    }
  }

  void openPayouts() => Get.toNamed(Routes.PARTNER_PAYOUTS);

  void openLanguage() => Get.toNamed(Routes.LANGUAGE);

  void openDataPrivacy() =>
      Get.toNamed(Routes.DATA_PRIVACY, arguments: AboutAudience.partner);

  void openCustomerSupport() => Get.toNamed(Routes.CUSTOMER_SUPPORT);

  void openAbout() =>
      Get.toNamed(Routes.ABOUT, arguments: AboutAudience.partner);

  /// To the traveller login (traveller and partner accounts are separate).
  Future<void> switchToTraveller() => switchSideToSignIn(AppSide.traveller);

  Future<void> logout() async {
    try {
      await _authService.logout();
    } on ApiException catch (error) {
      // The local session is cleared regardless of the API result.
      Get.log('Logout request failed: $error');
    }

    await _tokenStore.clear();
    _partnerService.clearCache();
    await Get.offAllNamed(Routes.SIGN_IN);
  }
}
