import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../data/services/app_mode.dart';
import '../data/services/legal_consent.dart';
import '../data/services/listing_links.dart';
import '../data/services/push_notifications.dart';
import '../data/services/welcome_tour.dart';
import 'admin_guard.dart';
import 'app_pages.dart';

/// Opens the first screen after launch or sign-in, then whatever the user
/// arrived through: a tapped notification or a shared listing link.
///
/// [afterSignIn]: someone who just signed in on this phone sees the welcome
/// tour first (once per side of the app; never admins), which then lands
/// here again with the same [route].
///
/// Not `await Get.offAllNamed(...)`: that future only completes when the new
/// screen is closed, so anything after it would never run.
Future<void> goToLanding(String route, {bool afterSignIn = false}) async {
  // The account's record that it agreed to this side's terms and privacy
  // policy (ticked on the login screen). Not awaited: it mustn't hold up
  // the next screen.
  if (afterSignIn) LegalConsent.recordForAccount(AppMode.side.value);
  if (afterSignIn &&
      !AdminSession.isAdmin &&
      !WelcomeTour.hasSeen(AppMode.side.value)) {
    Get.offAllNamed(Routes.WELCOME_TOUR, arguments: route);
    return;
  }
  Get.offAllNamed(route);
  // Profile first: the tap or link waits until it's done (the profile
  // screen lands here again with Home).
  if (route == Routes.COMPLETE_PROFILE) return;
  await WidgetsBinding.instance.endOfFrame;
  PushNotifications.openPendingTap();
  ListingLinks.openPending();
}
