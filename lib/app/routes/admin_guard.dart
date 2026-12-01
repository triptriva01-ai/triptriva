import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../data/models/user.dart';
import '../data/providers/token_store.dart';
import '../data/services/app_mode.dart';
import '../data/services/auth_service.dart';
import 'app_pages.dart';

/// Keeps non-admins out of the admin routes.
///
/// [redirect] runs synchronously before the page is built, so it can only use
/// what is already in memory — the answer cached by [AdminSession].
///
/// This hides the screens; it does not protect the data. Every
/// `/api/admin/*` endpoint enforces the rule itself.
class AdminGuard extends GetMiddleware {
  @override
  RouteSettings? redirect(String? route) {
    if (AdminSession.isAdmin) {
      return null;
    }
    // Send them back where they came from rather than to a dead end.
    return const RouteSettings(name: Routes.PROFILE);
  }
}

/// The signed-in user and whether they may open the admin panel.
///
/// The app holds no list of admin accounts: the server decides, and reports
/// it as `canAccessAdminPanel` on `GET /api/auth/me`.
abstract final class AdminSession {
  static User? _current;
  static bool _canOpenAdmin = false;
  static bool _needsPayoutAccount = false;

  static User? get current => _current;

  static bool get isAdmin => _current != null && _canOpenAdmin;

  /// An approved partner who hasn't verified a bank account yet: the partner
  /// app opens on the verification screen until they do.
  static bool get needsPayoutAccount =>
      _current?.isPartner == true && _needsPayoutAccount;

  /// The partner just verified their account.
  static void payoutAccountVerified() => _needsPayoutAccount = false;

  /// Called whenever a fresh user arrives. Responses other than `/me` don't
  /// carry the admin flag; for the same account the last known answer stands,
  /// for a different account it resets to "no".
  static void remember(User? user) {
    if (user == null) {
      clear();
      return;
    }
    final flag = user.canAccessAdminPanel;
    if (flag != null) {
      _canOpenAdmin = flag;
    } else if (user.id != _current?.id) {
      _canOpenAdmin = false;
    }
    final needsAccount = user.needsPayoutAccount;
    if (needsAccount != null) {
      _needsPayoutAccount = needsAccount;
    } else if (user.id != _current?.id) {
      _needsPayoutAccount = false;
    }
    _current = user;
  }

  static void clear() {
    _current = null;
    _canOpenAdmin = false;
    _needsPayoutAccount = false;
  }

  /// Where to land once authenticated.
  ///
  /// Every entry point — Google sign-in, OTP verification and the splash
  /// session restore — goes through here, so an admin lands in the admin
  /// panel no matter how they got in, and someone on the partner side
  /// reopens on the partner app.
  static String landingRoute() {
    if (isAdmin) return Routes.ADMIN_REVENUE;
    if (AppMode.isPartner) return partnerLandingRoute();
    return needsProfile ? Routes.COMPLETE_PROFILE : Routes.HOME;
  }

  /// A traveller without a name or email yet — typically a new account made
  /// by signing in with a phone code. They add both before reaching Home.
  static bool get needsProfile {
    final user = _current;
    if (user == null) return false;
    return user.name.trim().isEmpty || user.email.trim().isEmpty;
  }

  /// The partner app's first screen: the dashboard for an approved partner
  /// (after they've verified a bank account for payouts), otherwise the page
  /// that explains how to become one (and checks with the server, in case
  /// the approval is newer than what's cached).
  static String partnerLandingRoute() {
    if (_current?.isPartner != true) return Routes.PARTNER_START;
    return needsPayoutAccount
        ? Routes.PARTNER_BANK_VERIFY
        : Routes.PARTNER_DASHBOARD;
  }

  /// Fetches the signed-in user from the server, replacing whatever was
  /// cached — call right after sign-in, so a previous account's answer can't
  /// leak into the new session. Null if it can't be loaded.
  static Future<User?> refresh() async {
    clear();
    if (!Get.find<TokenStore>().isLoggedIn) return null;
    try {
      remember(await Get.find<AuthService>().me());
    } on Object catch (error) {
      Get.log('Admin session load failed: $error');
    }
    return _current;
  }

  /// Like [refresh], but keeps a warm cache — for deep links on a cold start.
  static Future<User?> ensureLoaded() async {
    if (_current != null) return _current;
    return refresh();
  }
}
