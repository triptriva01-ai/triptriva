import 'dart:io';

import 'package:get/get.dart';
import 'package:path_provider/path_provider.dart';

import '../constants/api_endpoints.dart';
import '../providers/api_client.dart';
import 'app_mode.dart';

/// Whether "I agree to the Terms & Conditions and Privacy Policy" has been
/// ticked on this phone, per side of the app (travellers and partners agree
/// to different documents). The login screen still starts unticked each
/// time; this record is what [recordForAccount] sends after sign-in.
///
/// Remembered against [version]: when the documents change, bump it and
/// everyone is asked again. Survives sign-out, like the chosen side. The
/// account's own record of the agreement is kept by the server — see
/// [recordForAccount], sent after each sign-in.
abstract final class LegalConsent {
  /// The documents' effective date. Change it whenever the terms or privacy
  /// policies in assets/legal change, so users agree to the new ones.
  static const version = '2026-12-25';

  static const _fileName = 'legal_consent';

  /// Sides agreed to at [version], e.g. {"traveller"}.
  static final Set<String> _accepted = {};
  static File? _file;

  /// Call once at start-up, before the first route is built.
  static Future<void> load() async {
    try {
      _file = File(
        '${(await getApplicationSupportDirectory()).path}/$_fileName',
      );
      if (await _file!.exists()) {
        // One "side:version" per line; older versions are ignored.
        for (final line in (await _file!.readAsString()).split('\n')) {
          final parts = line.trim().split(':');
          if (parts.length == 2 && parts[1] == version) {
            _accepted.add(parts[0]);
          }
        }
      }
    } catch (error) {
      Get.log('Legal consent state unavailable: $error');
    }
  }

  static bool hasAccepted(AppSide side) => _accepted.contains(side.name);

  /// Ticked (true) or unticked (false) on the login screen.
  static Future<void> set(AppSide side, bool accepted) async {
    final changed = accepted
        ? _accepted.add(side.name)
        : _accepted.remove(side.name);
    if (!changed) return;
    try {
      await _file?.writeAsString(
        _accepted.map((s) => '$s:$version').join('\n'),
        flush: true,
      );
    } catch (error) {
      Get.log('Legal consent save failed: $error');
    }
  }

  /// Tells the server the signed-in account agreed, for the side it signed
  /// in on. Repeats are harmless there. Best effort: a failure is logged and
  /// sent again at the next sign-in.
  static Future<void> recordForAccount(AppSide side) async {
    if (!hasAccepted(side)) return;
    try {
      await Get.find<ApiClient>().postRequest(
        ProfileEndpoints.consents,
        body: {'side': side.name, 'version': version},
      );
    } catch (error) {
      Get.log('Recording legal consent failed: $error');
    }
  }
}
