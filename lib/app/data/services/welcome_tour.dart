import 'dart:io';

import 'package:get/get.dart';
import 'package:path_provider/path_provider.dart';

import 'app_mode.dart';

/// Whether this phone has already shown the welcome tour, per side of the
/// app (travellers and partners each get their own tour, once).
///
/// Kept on the phone, not the account: it is about this install, and it
/// survives sign-out so signing back in doesn't replay it.
abstract final class WelcomeTour {
  static const _fileName = 'welcome_tour_seen';

  static final Set<String> _seen = {};
  static File? _file;

  /// Call once at start-up, before the first route is built.
  static Future<void> load() async {
    try {
      _file = File(
        '${(await getApplicationSupportDirectory()).path}/$_fileName',
      );
      if (await _file!.exists()) {
        _seen.addAll(
          (await _file!.readAsString())
              .split(',')
              .map((side) => side.trim())
              .where((side) => side.isNotEmpty),
        );
      }
    } catch (error) {
      Get.log('Welcome tour state unavailable: $error');
    }
  }

  static bool hasSeen(AppSide side) => _seen.contains(side.name);

  static Future<void> markSeen(AppSide side) async {
    if (!_seen.add(side.name)) return;
    try {
      await _file?.writeAsString(_seen.join(','), flush: true);
    } catch (error) {
      Get.log('Welcome tour save failed: $error');
    }
  }
}
