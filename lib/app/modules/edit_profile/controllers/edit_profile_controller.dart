import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import '../../../data/models/user.dart';
import '../../../data/providers/api_exception.dart';
import '../../../data/providers/token_store.dart';
import '../../../data/services/auth_service.dart';
import '../../../data/services/users_service.dart';
import '../../../routes/admin_guard.dart';
import '../../../routes/app_pages.dart';
import '../../../routes/landing.dart';
import '../constants/edit_profile_constants.dart';
import '../widgets/verify_code_dialog.dart';
import '../../../utils/dispose_later.dart';
import '../../../utils/photo_picker.dart';
import '../../../widgets/photo_options_sheet.dart';

/// Profile page FR-03 — edit name, email, phone and photo. (Sign-in is by
/// code or Google/Apple, so there is no password to change here.)
///
/// With [completing] it is the required step after a new traveller's first
/// sign-in: no way back, name and a confirmed email must both be filled in,
/// and saving continues to Home.
class EditProfileController extends GetxController {
  EditProfileController({this.completing = false});

  final bool completing;

  final UsersService _usersService = Get.find<UsersService>();
  final AuthService _authService = Get.find<AuthService>();
  final TokenStore _tokenStore = Get.find<TokenStore>();

  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final phoneController = TextEditingController();

  final user = Rxn<User>();
  final avatarUrl = ''.obs;
  final isLoading = false.obs;
  final isSaving = false.obs;
  final isUploadingPhoto = false.obs;

  @override
  void onInit() {
    super.onInit();
    loadProfile();
  }

  @override
  void onClose() {
    disposeLater([nameController, emailController, phoneController]);
    super.onClose();
  }

  Future<void> loadProfile() async {
    if (!_tokenStore.isLoggedIn) {
      _error(EditProfileStrings.signInRequired);
      return;
    }

    isLoading.value = true;
    try {
      final current = await _authService.me();
      _populate(current);
    } on ApiException catch (error) {
      _error(error.message);
    } finally {
      isLoading.value = false;
    }
  }

  void _populate(User current) {
    user.value = current;
    nameController.text = current.name;
    emailController.text = current.email;
    phoneController.text = current.phone;
    avatarUrl.value = current.avatarUrl ?? '';
  }

  /// "Change Picture": straight to the picker when there's no photo yet,
  /// otherwise a choice between a new photo and removing the current one.
  Future<void> changePicture() async {
    if (isUploadingPhoto.value) {
      return;
    }
    if (avatarUrl.value.isEmpty) {
      return _pickNewPicture();
    }
    await PhotoOptionsSheet.show(
      onChoose: _pickNewPicture,
      onRemove: _removePicture,
    );
  }

  Future<void> _removePicture() async {
    if (isUploadingPhoto.value) {
      return;
    }
    try {
      isUploadingPhoto.value = true;
      final updated = await _usersService.removeAvatar();
      user.value = updated;
      avatarUrl.value = updated.avatarUrl ?? '';
      Get.snackbar(
        EditProfileStrings.savedTitle,
        EditProfileStrings.photoRemovedMessage,
        duration: EditProfileDurations.snackbar,
        snackPosition: SnackPosition.BOTTOM,
      );
    } on ApiException catch (error) {
      _error(error.message);
    } catch (error) {
      Get.log('Removing the profile photo failed: $error');
      _error('$error');
    } finally {
      isUploadingPhoto.value = false;
    }
  }

  /// Picks an image and uploads it immediately, so the new photo is visible
  /// before the rest of the form is saved.
  Future<void> _pickNewPicture() async {
    if (isUploadingPhoto.value) {
      return;
    }

    try {
      final picked = await PhotoPicker.pickOne(
        ImageSource.gallery,
        // Downscale on the device: full-resolution camera images are several
        // megabytes and would hit the server's 5 MB limit.
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );

      if (picked == null) {
        return; // Cancelled — not an error.
      }

      isUploadingPhoto.value = true;
      final updated = await _usersService.uploadAvatar(picked.path);
      user.value = updated;
      avatarUrl.value = updated.avatarUrl ?? '';

      Get.snackbar(
        EditProfileStrings.savedTitle,
        EditProfileStrings.photoSavedMessage,
        duration: EditProfileDurations.snackbar,
        snackPosition: SnackPosition.BOTTOM,
      );
    } on ApiException catch (error) {
      _error(error.message);
    } catch (error) {
      Get.log('Avatar upload failed: $error');
      _error('$error');
    } finally {
      isUploadingPhoto.value = false;
    }
  }

  /// Saves the name directly. A new email or phone is a sign-in identity, so
  /// each is confirmed with a code sent to it before the server accepts it.
  Future<void> save() async {
    final current = user.value;
    if (current == null || isSaving.value) {
      return;
    }

    final name = _changed(nameController.text, current.name);
    final email = _changed(emailController.text, current.email);
    final phone = _changed(phoneController.text, current.phone);

    if (completing) {
      final problem = requiredFieldsProblem(
        name: nameController.text,
        email: emailController.text,
      );
      if (problem != null) {
        _error(problem, title: EditProfileStrings.requiredTitle);
        return;
      }
      if (name == null && email == null && phone == null) {
        return _finish(current); // Both were already there.
      }
    } else if (email != null && !isValidEmail(email)) {
      _error(EditProfileStrings.emailInvalid);
      return;
    }

    if (name == null && email == null && phone == null) {
      _error(EditProfileStrings.nothingToSave);
      return;
    }

    isSaving.value = true;
    var updated = current;
    try {
      if (name != null) {
        updated = await _usersService.updateMe(name: name);
        user.value = updated;
      }
      if (email != null) {
        final next = await _confirmEmail(email);
        if (next == null) return _cancelled(updated);
        updated = next;
        user.value = updated;
      }
      if (phone != null) {
        final next = await _confirmPhone(phone);
        if (next == null) return _cancelled(updated);
        updated = next;
      }

      _populate(updated);
      if (completing) return _finish(updated);
      Get.snackbar(
        EditProfileStrings.savedTitle,
        EditProfileStrings.savedMessage,
        duration: EditProfileDurations.snackbar,
        snackPosition: SnackPosition.BOTTOM,
      );

      // Hand the fresh user back so the Profile screen updates behind us.
      Get.back(result: updated);
    } on ApiException catch (error) {
      _error(error.message);
    } finally {
      isSaving.value = false;
    }
  }

  /// Null when the user backs out of the code dialog.
  Future<User?> _confirmEmail(String email) async {
    await _usersService.requestEmailCode(email);
    final code = await showVerifyCodeDialog(destination: email);
    if (code == null) return null;
    return _usersService.confirmEmail(email: email, code: code);
  }

  Future<User?> _confirmPhone(String phone) async {
    await _authService.requestPhoneOtp(phone);
    final code = await showVerifyCodeDialog(destination: phone);
    if (code == null) return null;
    return _authService.verifyPhone(phone: phone, code: code);
  }

  /// Keeps whatever was already saved and puts the unconfirmed field back.
  void _cancelled(User saved) {
    _populate(saved);
    _error(EditProfileStrings.verifyCancelled);
  }

  /// What's missing or wrong on the required step, or null when it can be
  /// saved.
  static String? requiredFieldsProblem({
    required String name,
    required String email,
  }) {
    if (name.trim().isEmpty) return EditProfileStrings.nameRequired;
    if (email.trim().isEmpty) return EditProfileStrings.emailRequired;
    if (!isValidEmail(email.trim())) return EditProfileStrings.emailInvalid;
    return null;
  }

  static bool isValidEmail(String email) =>
      RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email);

  /// The required step is done: on to Home, then any link or notification
  /// tap that was waiting.
  Future<void> _finish(User updated) async {
    AdminSession.remember(updated);
    if (AdminSession.needsProfile) {
      // Shouldn't happen (the server returned the fields we just saved).
      _error(
        EditProfileStrings.emailRequired,
        title: EditProfileStrings.requiredTitle,
      );
      return;
    }
    await goToLanding(AdminSession.landingRoute());
  }

  /// Leaving the required step means signing out — there's no app to go
  /// back to without a profile.
  Future<void> signOut() async {
    try {
      await _authService.logout();
    } on ApiException catch (error) {
      // Signed out on this phone regardless of the server's answer.
      Get.log('Logout request failed: $error');
      await _tokenStore.clear();
    }
    AdminSession.clear();
    Get.offAllNamed(Routes.SIGN_IN);
  }

  String? _changed(String input, String original) {
    final trimmed = input.trim();
    if (trimmed.isEmpty || trimmed == original) {
      return null;
    }
    return trimmed;
  }

  void goBack() => Get.back();

  void _error(String message, {String title = EditProfileStrings.failedTitle}) {
    Get.snackbar(
      title,
      message,
      duration: EditProfileDurations.snackbar,
      snackPosition: SnackPosition.BOTTOM,
    );
  }
}
