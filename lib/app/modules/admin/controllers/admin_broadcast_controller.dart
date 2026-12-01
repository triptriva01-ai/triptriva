import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../data/providers/api_exception.dart';
import '../../../theme/app_theme.dart';
import '../constants/admin_constants.dart';
import '../widgets/admin_nav.dart';
import 'admin_controller.dart';
import '../../../utils/dispose_later.dart';

/// Admin — send an offer or announcement to app users. It lands in their
/// in-app notifications and on their phones.
class AdminBroadcastController extends AdminBaseController {
  @override
  int get tabIndex => AdminNav.profile;

  static const audiences = <String>[
    AdminStrings.broadcastAll,
    AdminStrings.broadcastTravellers,
    AdminStrings.broadcastPartners,
  ];
  static const _audienceValues = <String>['all', 'normal', 'partner'];

  static const kinds = <String>[
    AdminStrings.broadcastOffer,
    AdminStrings.broadcastAnnouncement,
  ];
  static const _kindValues = <String>['offer', 'system'];

  final audience = 0.obs;
  final kind = 0.obs;
  final isSending = false.obs;

  final title = TextEditingController();
  final message = TextEditingController();
  final link = TextEditingController();

  @override
  void onClose() {
    disposeLater([title, message, link]);
    super.onClose();
  }

  Future<void> send() async {
    final heading = title.text.trim();
    final body = message.text.trim();
    final url = link.text.trim();
    if (heading.isEmpty || body.isEmpty) {
      _snack(AdminStrings.broadcast, AdminStrings.broadcastNeedsText);
      return;
    }
    if (url.isNotEmpty && !url.startsWith('https://')) {
      _snack(AdminStrings.broadcast, AdminStrings.broadcastBadLink);
      return;
    }

    final who = audiences[audience.value].toLowerCase();
    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        title: const Text(AdminStrings.broadcastConfirmTitle),
        content: Text(AdminStrings.broadcastConfirm(who)),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text(AdminStrings.cancel),
          ),
          FilledButton(
            onPressed: () => Get.back(result: true),
            child: const Text(AdminStrings.broadcastSend),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    isSending.value = true;
    try {
      final result = await adminService.broadcast({
        'type': _kindValues[kind.value],
        'audience': _audienceValues[audience.value],
        'title': heading,
        'body': body,
        if (url.isNotEmpty) 'targetType': 'url',
        if (url.isNotEmpty) 'targetId': url,
      });
      final count = result is Map && result['recipients'] is num
          ? (result['recipients'] as num).toInt()
          : 0;
      title.clear();
      message.clear();
      link.clear();
      _snack(AdminStrings.doneTitle, AdminStrings.broadcastSent(count));
    } on ApiException catch (error) {
      _snack(AdminStrings.errorTitle, error.message);
    } finally {
      isSending.value = false;
    }
  }

  void _snack(String title, String message) => Get.snackbar(
    title,
    message,
    duration: AdminDurations.snackbar,
    snackPosition: SnackPosition.BOTTOM,
    backgroundColor: AppTheme.white,
  );
}
