import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../data/providers/api_exception.dart';
import '../../../data/providers/token_store.dart';
import '../../../data/services/app_mode.dart';
import '../../../data/services/partner_service.dart';
import '../../../data/services/profile_service.dart';
import '../../../routes/admin_guard.dart';
import '../../../routes/app_pages.dart';
import '../../../widgets/trip_loader.dart';
import '../../legal/legal_document.dart';
import '../constants/account_settings_constants.dart';
import '../constants/data_privacy_constants.dart';
import '../../../utils/dispose_later.dart';

/// Data Control & Privacy: the terms, the privacy policy, and deleting the
/// account (DPDP Act 2023; app-store account deletion rules).
class DataPrivacyController extends GetxController {
  final ProfileService _profileService = Get.find<ProfileService>();

  /// Typed on the delete screen; deletion needs the exact word.
  final confirmation = TextEditingController();
  final confirmText = ''.obs;
  final isDeleting = false.obs;

  bool get canConfirmDelete =>
      confirmText.value.trim().toUpperCase() ==
          DataPrivacyStrings.confirmWord &&
      !isDeleting.value;

  bool get _isPartner =>
      Get.arguments == AboutAudience.partner || AppMode.isPartner;

  /// Partners see the partner terms; everyone else the user terms.
  LegalDoc get terms => LegalDoc.termsFor(partner: _isPartner);

  /// Likewise for the privacy policy.
  LegalDoc get privacyPolicy => LegalDoc.privacyFor(partner: _isPartner);

  @override
  void onInit() {
    super.onInit();
    confirmation.addListener(() => confirmText.value = confirmation.text);
  }

  @override
  void onClose() {
    disposeLater([confirmation]);
    super.onClose();
  }

  // ── Policies ────────────────────────────────────────────────────────

  void openPrivacyPolicy() =>
      Get.toNamed(Routes.LEGAL, arguments: privacyPolicy);

  void openTerms() => Get.toNamed(Routes.LEGAL, arguments: terms);

  // ── Delete account ──────────────────────────────────────────────────

  /// Checks with the server first: if something has to be settled, says
  /// what; otherwise opens the confirmation screen.
  Future<void> startDeletion() async {
    try {
      final result = await TripLoader.during(
        _profileService.checkAccountDeletion,
      );
      final blockers = result is Map && result['blockers'] is List
          ? (result['blockers'] as List).map((b) => '$b').toList()
          : const <String>[];
      if (blockers.isNotEmpty) {
        await Get.dialog<void>(_BlockersDialog(blockers: blockers));
        return;
      }
      confirmation.clear();
      Get.toNamed(Routes.DELETE_ACCOUNT);
    } on ApiException catch (error) {
      _notice(DataPrivacyStrings.deleteFailed, error.message);
    }
  }

  Future<void> confirmDeletion() async {
    if (!canConfirmDelete) return;
    isDeleting.value = true;
    try {
      await TripLoader.during(_profileService.deleteAccount);
    } on ApiException catch (error) {
      // 409: something changed since the check (e.g. a new booking).
      _notice(DataPrivacyStrings.deleteFailed, error.message);
      return;
    } finally {
      isDeleting.value = false;
    }

    // The account is gone: nothing of it may stay on this phone.
    await Get.find<TokenStore>().clear();
    AdminSession.clear();
    await AppMode.set(AppSide.traveller);
    if (Get.isRegistered<PartnerService>()) {
      Get.find<PartnerService>().clearCache();
    }
    await Get.offAllNamed(Routes.SIGN_IN);
    _notice(DataPrivacyStrings.deletedTitle, DataPrivacyStrings.deletedMessage);
  }

  void goBack() => Get.back();

  void _notice(String title, String message) =>
      Get.snackbar(title, message, snackPosition: SnackPosition.BOTTOM);
}

class _BlockersDialog extends StatelessWidget {
  const _BlockersDialog({required this.blockers});

  final List<String> blockers;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text(DataPrivacyStrings.blockedTitle),
      content: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(DataPrivacyStrings.blockedIntro),
            for (final blocker in blockers)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text('•  $blocker'),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Get.back(),
          child: const Text(DataPrivacyStrings.ok),
        ),
      ],
    );
  }
}
