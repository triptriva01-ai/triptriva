import 'dart:io';

import 'package:get/get.dart';
import 'package:path_provider/path_provider.dart';

/// Which side of the app someone uses: booking trips, or running a business.
enum AppSide { traveller, partner }

/// Remembers the side last chosen — on the login screen, or by switching in
/// a profile — so the app reopens there without asking again.
///
/// It is a preference, not a permission: a partner screen only shows data
/// the server agrees the account may see. It survives sign-out on purpose,
/// so a partner who signs out comes back to the partner login.
abstract final class AppMode {
  static const _fileName = 'app_mode';

  static final side = AppSide.traveller.obs;

  static bool get isPartner => side.value == AppSide.partner;

  static File? _file;

  /// Call once at start-up, before the first route is built.
  static Future<void> load() async {
    try {
      _file = File(
        '${(await getApplicationSupportDirectory()).path}/$_fileName',
      );
      if (await _file!.exists()) {
        final saved = (await _file!.readAsString()).trim();
        side.value = saved == AppSide.partner.name
            ? AppSide.partner
            : AppSide.traveller;
      }
    } catch (error) {
      Get.log('App mode unavailable: $error');
    }
  }

  static Future<void> set(AppSide value) async {
    side.value = value;
    try {
      await _file?.writeAsString(value.name, flush: true);
    } catch (error) {
      Get.log('App mode save failed: $error');
    }
  }
}
