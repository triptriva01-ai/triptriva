import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../data/models/user.dart';
import '../../../data/providers/api_exception.dart';
import '../../../theme/app_theme.dart';
import '../constants/admin_constants.dart';
import '../widgets/admin_nav.dart';
import 'admin_controller.dart';
import '../../../utils/dispose_later.dart';

/// Admin — send an offer or announcement to app users: everyone, every
/// traveller, every partner, or one person. It lands in their in-app
/// notifications and on their phones.
///
/// Opened with a [User] as the route argument (from the user details sheet),
/// it starts on "One person" with that user chosen.
class AdminBroadcastController extends AdminBaseController {
  @override
  int get tabIndex => AdminNav.profile;

  static const audiences = <String>[
    AdminStrings.broadcastAll,
    AdminStrings.broadcastTravellers,
    AdminStrings.broadcastPartners,
    AdminStrings.broadcastOnePerson,
  ];
  static const _audienceValues = <String>['all', 'normal', 'partner', 'user'];
  static const onePerson = 3;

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

  // ── One person ─────────────────────────────────────────────────────
  final search = TextEditingController();
  final query = ''.obs;
  final matches = <User>[].obs;
  final isSearching = false.obs;
  final recipient = Rxn<User>();

  /// Only the newest search may fill [matches].
  int _searchId = 0;

  bool get isOnePerson => audience.value == onePerson;

  @override
  void onInit() {
    super.onInit();
    final picked = Get.arguments;
    if (picked is User && !picked.isAdmin) {
      audience.value = onePerson;
      recipient.value = picked;
    }
    debounce<String>(
      query,
      _search,
      time: const Duration(milliseconds: 350),
    );
  }

  @override
  void onClose() {
    disposeLater([title, message, link, search]);
    super.onClose();
  }

  void onQueryChanged(String value) => query.value = value.trim();

  void choose(User user) {
    recipient.value = user;
    search.clear();
    query.value = '';
    matches.clear();
  }

  void clearRecipient() => recipient.value = null;

  Future<void> _search(String text) async {
    final id = ++_searchId;
    if (text.length < 2) {
      matches.clear();
      isSearching.value = false;
      return;
    }
    isSearching.value = true;
    try {
      final data = await adminService.getUsers(
        query: {'type': 'all', 'status': 'active', 'search': text, 'limit': 20},
      );
      if (id != _searchId) return;
      final items = data is Map ? data['items'] : data;
      matches.assignAll(
        (items is List ? items : const [])
            .whereType<Map<String, dynamic>>()
            .map(User.fromJson)
            .where((u) => !u.isAdmin),
      );
    } on ApiException catch (error) {
      if (id == _searchId) showError(error);
    } finally {
      if (id == _searchId) isSearching.value = false;
    }
  }

  static String nameOf(User user) => user.name.isNotEmpty
      ? user.name
      : user.email.isNotEmpty
      ? user.email
      : user.phone;

  Future<void> send() async {
    final heading = title.text.trim();
    final body = message.text.trim();
    final url = link.text.trim();
    final person = recipient.value;
    if (isOnePerson && person == null) {
      _snack(AdminStrings.broadcast, AdminStrings.broadcastPickPerson);
      return;
    }
    if (heading.isEmpty || body.isEmpty) {
      _snack(AdminStrings.broadcast, AdminStrings.broadcastNeedsText);
      return;
    }
    if (url.isNotEmpty && !url.startsWith('https://')) {
      _snack(AdminStrings.broadcast, AdminStrings.broadcastBadLink);
      return;
    }

    final who = isOnePerson
        ? nameOf(person!)
        : audiences[audience.value].toLowerCase();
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
        if (isOnePerson) 'userId': person!.id,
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
      _snack(
        AdminStrings.doneTitle,
        isOnePerson
            ? '${AdminStrings.broadcastSent(count)}: $who'
            : AdminStrings.broadcastSent(count),
      );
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
