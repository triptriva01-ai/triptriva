import 'package:flutter/material.dart';

import 'package:get/get.dart';

import 'app/data/initial_binding.dart';
import 'app/data/providers/offline_cache.dart';
import 'app/data/providers/token_store.dart';
import 'app/data/services/app_mode.dart';
import 'app/data/services/legal_consent.dart';
import 'app/data/services/listing_links.dart';
import 'app/data/services/push_notifications.dart';
import 'app/data/services/welcome_tour.dart';
import 'app/routes/app_pages.dart';
import 'app/theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Restore any saved session before the first route is built, so the splash
  // screen already knows whether the user is signed in.
  final tokenStore = TokenStore();
  await tokenStore.init();
  Get.put<TokenStore>(tokenStore, permanent: true);

  // Last-seen user and reservations, for opening the app without a
  // connection. Nothing is kept for a phone that isn't signed in.
  final offlineCache = await OfflineCache().init();
  if (!tokenStore.canRestoreSession) await offlineCache.clear();
  Get.put<OfflineCache>(offlineCache, permanent: true);

  // Traveller or partner side — the app reopens where it was left.
  await AppMode.load();
  await WelcomeTour.load();
  await LegalConsent.load();

  // Phone notifications (does nothing until Firebase is configured).
  await PushNotifications.init();

  // Shared listing links (triptriva.com/stay/…) that open the app.
  await ListingLinks.init();

  runApp(
    GetMaterialApp(
      title: 'Trip Trivia',
      debugShowCheckedModeBanner: false,
      // Green and white everywhere, including stock dialogs and pickers.
      theme: AppTheme.light,
      themeMode: ThemeMode.light,
      initialBinding: InitialBinding(),
      initialRoute: AppPages.INITIAL,
      getPages: AppPages.routes,
      builder: (context, child) {
        // Honour the device's font-size setting, but stop the extreme end of
        // the range (Android allows 2x) from bursting fixed-height chrome such
        // as the bottom nav and button rows. Layouts flex up to this point.
        final scaler = MediaQuery.textScalerOf(context).clamp(
          minScaleFactor: 1,
          maxScaleFactor: 1.3,
        );
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: scaler),
          child: child ?? const SizedBox.shrink(),
        );
      },
    ),
  );
}
