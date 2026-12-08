import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../data/providers/api_exception.dart';
import '../../../data/services/profile_service.dart';
import '../constants/account_settings_constants.dart';
import '../../../utils/dispose_later.dart';

void _showError(Object error) {
  Get.snackbar(
    AccountSettingsStrings.errorTitle,
    error is ApiException ? error.message : '$error',
    snackPosition: SnackPosition.BOTTOM,
  );
}

void _showInfo(String title, [String message = '']) {
  Get.snackbar(title, message, snackPosition: SnackPosition.BOTTOM);
}

String? _platformName() {
  if (Platform.isAndroid) return 'android';
  if (Platform.isIOS) return 'ios';
  return null;
}

// ─────────────────────────────── Language ───────────────────────────────

/// The account's preferred language (`GET`/`PUT /api/users/language`).
class LanguageController extends GetxController {
  final ProfileService _profileService = Get.find<ProfileService>();

  final selected = AccountSettingsConfig.defaultLanguageCode.obs;
  final isLoading = false.obs;
  final savingCode = ''.obs;

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    isLoading.value = true;
    try {
      final data = await _profileService.getLanguage();
      final code = data is Map ? data['languageCode'] : null;
      // A language picked before it was withdrawn falls back to the default.
      if (code is String &&
          AccountSettingsConfig.languages.any((l) => l.code == code)) {
        selected.value = code;
      }
    } catch (error) {
      Get.log('Language load failed: $error');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> choose(String code) async {
    if (code == selected.value || savingCode.value.isNotEmpty) {
      return;
    }
    final previous = selected.value;
    selected.value = code;
    savingCode.value = code;
    try {
      await _profileService.setLanguage(code);
      _showInfo(AccountSettingsStrings.languageSaved);
    } catch (error) {
      selected.value = previous;
      _showError(error);
    } finally {
      savingCode.value = '';
    }
  }

  void goBack() => Get.back();
}

// ─────────────────────────── Customer support ───────────────────────────

/// "Enter your problem" plus the support phone lines.
class CustomerSupportController extends GetxController {
  final ProfileService _profileService = Get.find<ProfileService>();

  final problem = TextEditingController();
  final length = 0.obs;
  final isSending = false.obs;

  @override
  void onInit() {
    super.onInit();
    problem.addListener(() => length.value = problem.text.trim().length);
  }

  @override
  void onClose() {
    disposeLater([problem]);
    super.onClose();
  }

  Future<void> submit() async {
    if (length.value < AccountSettingsStrings.minMessageLength) {
      _showInfo(AccountSettingsStrings.messageTooShort);
      return;
    }
    isSending.value = true;
    try {
      await _profileService.submitFeedback(
        problem.text.trim(),
        category: 'support',
        platform: _platformName(),
      );
      problem.clear();
      _showInfo(
        AccountSettingsStrings.supportTitle,
        AccountSettingsStrings.supportSent,
      );
    } catch (error) {
      _showError(error);
    } finally {
      isSending.value = false;
    }
  }

  Future<void> call(SupportLine line) async {
    if (line.phone.isEmpty) {
      _showInfo(line.label, AccountSettingsStrings.supportLineUnavailable);
      return;
    }
    final launched = await launchUrl(Uri(scheme: 'tel', path: line.phone));
    if (!launched) {
      _showInfo(line.label, AccountSettingsStrings.callFailed);
    }
  }

  void goBack() => Get.back();
}
