import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../data/services/listing_links.dart';
import '../data/services/push_notifications.dart';
import 'app_pages.dart';

/// Opens the first screen after launch or sign-in, then whatever the user
/// arrived through: a tapped notification or a shared listing link.
///
/// Not `await Get.offAllNamed(...)`: that future only completes when the new
/// screen is closed, so anything after it would never run.
Future<void> goToLanding(String route) async {
  Get.offAllNamed(route);
  // Profile first: the tap or link waits until it's done (the profile
  // screen lands here again with Home).
  if (route == Routes.COMPLETE_PROFILE) return;
  await WidgetsBinding.instance.endOfFrame;
  PushNotifications.openPendingTap();
  ListingLinks.openPending();
}
