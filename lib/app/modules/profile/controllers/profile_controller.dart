import 'package:get/get.dart';

import '../../../data/models/user.dart';
import '../../../data/providers/api_exception.dart';
import '../../../data/providers/token_store.dart';
import '../../../data/services/app_mode.dart';
import '../../../data/services/auth_service.dart';
import '../../../data/services/users_service.dart';
import '../../../routes/admin_guard.dart';
import '../../../routes/app_pages.dart';
import '../../account_settings/constants/account_settings_constants.dart';
import '../constants/profile_constants.dart';

/// Page 4 — Profile. Backs FR-01 … FR-08 of the user-side requirements.
class ProfileController extends GetxController {
  final UsersService _usersService = Get.find<UsersService>();
  final AuthService _authService = Get.find<AuthService>();
  final TokenStore _tokenStore = Get.find<TokenStore>();

  /// Index of the active bottom-nav destination (3 = Profile).
  static const profileTabIndex = 3;

  final name = ''.obs;
  final phone = ''.obs;
  final avatarUrl = ''.obs;
  final isLoading = false.obs;
  final currentTab = profileTabIndex.obs;

  /// Whether to offer the admin panel — the server's answer, cached by
  /// [AdminSession]. Only decides what is drawn; the server checks each call.
  final isAdmin = false.obs;

  @override
  void onInit() {
    super.onInit();
    // Offline, the account last seen stands in until the server answers.
    final cached = _authService.cachedUser;
    if (cached != null) _show(cached);
    loadProfile();
  }

  /// The user currently shown. Null until the signed-in account is known.
  final Rxn<User> user = Rxn<User>();

  /// FR-01 — the signed-in account, from `GET /api/auth/me`. Only ever the
  /// signed-in user: with no session there is nobody to show.
  Future<void> loadProfile() async {
    if (!_tokenStore.canRestoreSession) return;
    isLoading.value = true;
    try {
      _show(await _authService.me());
    } on ApiException catch (error) {
      // Offline or server down: keep showing the cached account.
      Get.log('Profile load failed: $error');
    } finally {
      isLoading.value = false;
    }
  }

  void _show(User loaded) {
    user.value = loaded;
    // Keeps AdminGuard able to answer synchronously.
    AdminSession.remember(loaded);
    isAdmin.value = AdminSession.isAdmin;
    name.value = loaded.name;
    phone.value = loaded.phone.isNotEmpty ? loaded.phone : loaded.email;
    avatarUrl.value = loaded.avatarUrl ?? '';
  }

  /// FR-03 — edit profile. Partial update; omitted fields stay as they are.
  Future<void> updateProfile({
    String? name,
    String? email,
    String? phone,
    String? language,
  }) async {
    final current = user.value;
    if (current == null) {
      return;
    }
    try {
      final updated = await _usersService.updateUser(
        current.id,
        name: name,
        email: email,
        phone: phone,
        language: language,
      );
      user.value = updated;
      this.name.value = updated.name;
      this.phone.value = updated.phone;
    } on ApiException catch (error) {
      Get.snackbar(
        ProfileStrings.errorTitle,
        error.message,
        duration: ProfileDurations.snackbar,
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  void openNotifications() => Get.toNamed(Routes.NOTIFICATIONS);

  /// Admin panel. Only reachable when [isAdmin]; [AdminGuard] turns away
  /// anyone who gets to the route another way.
  void openAdminPanel() => Get.toNamed(Routes.ADMIN_REVENUE);

  /// FR-02 — wishlist shortcut.
  void openWishlist() => Get.toNamed(Routes.WISHLIST);

  /// FR-03 — edit profile. Refreshes this screen with whatever comes back.
  Future<void> openEditProfile() async {
    final updated = await Get.toNamed(Routes.EDIT_PROFILE);
    if (updated is User) {
      user.value = updated;
      name.value = updated.name;
      phone.value = updated.phone;
      avatarUrl.value = updated.avatarUrl ?? '';
    }
  }

  /// FR-04 — partner banner. Switches to the partner side, still signed in:
  /// the dashboard for an approved partner, otherwise the page to list a
  /// business. The app reopens on the partner side from then on.
  Future<void> openPartnerRegistration() async {
    await AppMode.set(AppSide.partner);
    await Get.offAllNamed(AdminSession.partnerLandingRoute());
  }

  /// FR-05 — payment methods.

  void openLanguage() => Get.toNamed(Routes.LANGUAGE);

  void openCustomerSupport() => Get.toNamed(Routes.CUSTOMER_SUPPORT);

  /// FR-07 — privacy and data control.
  void openDataPrivacy() =>
      Get.toNamed(Routes.DATA_PRIVACY, arguments: AboutAudience.traveller);

  void onTabSelected(int index) {
    if (index == currentTab.value) {
      return;
    }
    switch (index) {
      case 0:
        Get.offNamed(Routes.HOME);
      case 1:
        Get.offNamed(Routes.RESERVATIONS);
      case 2:
        Get.offNamed(Routes.WISHLIST);
    }
  }

  /// FR-08 — secure logout: clear the session, then return to sign in.
  Future<void> logout() async {
    try {
      // Revokes the refresh token server-side, then clears local tokens.
      await _authService.logout();
    } on ApiException catch (error) {
      // The local session is cleared regardless of the API result.
      Get.log('Logout request failed: $error');
      await _tokenStore.clear();
    }

    AdminSession.clear();
    await Get.offAllNamed(Routes.SIGN_IN);
  }

  void _pending(String feature) {
    Get.snackbar(
      ProfileStrings.pendingTitle,
      ProfileStrings.pendingMessage(feature),
      duration: ProfileDurations.snackbar,
      snackPosition: SnackPosition.BOTTOM,
    );
  }
}
