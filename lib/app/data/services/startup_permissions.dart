import 'dart:io';

import 'package:get/get.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

/// Asks for every permission the app uses, once, the first time it opens.
///
/// Android and iOS never grant these at install; the system shows its own
/// prompt on first open instead. Each is asked only while still undecided,
/// so nothing is asked twice. If the user declines, the feature asks again
/// when it's used (e.g. the map's "use my location").
abstract final class StartupPermissions {
  static const _markerName = 'permissions_asked';

  /// What the app uses:
  /// - location: nearby stays, and pinning a listing on the map;
  /// - notifications: bookings, payouts and partners' new-booking alarms.
  ///
  /// Camera and photos are not asked here. Choosing photos uses the system
  /// picker, which needs no permission, so asking for it would only confuse
  /// ("I said no but can still pick photos"). The camera asks the first time
  /// it is used, and PhotoPicker explains if it was turned off.
  static List<Permission> get _wanted => [
    Permission.notification,
    Permission.locationWhenInUse,
  ];

  static Future<void> requestOnFirstOpen() async {
    if (!Platform.isAndroid && !Platform.isIOS) return;
    try {
      final marker = File(
        '${(await getApplicationSupportDirectory()).path}/$_markerName',
      );
      if (await marker.exists()) return;
      // Marked first, so a crash during a prompt can't make every launch ask.
      await marker.create(recursive: true);

      for (final permission in _wanted) {
        if (await permission.status.isDenied) {
          await permission.request();
        }
      }
    } catch (error) {
      // Never block opening the app over a permission prompt.
      Get.log('Start-up permission request failed: $error');
    }
  }
}
