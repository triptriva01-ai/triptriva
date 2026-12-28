import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import '../../../data/models/user.dart';
import '../../../data/providers/api_exception.dart';
import '../../../data/providers/token_store.dart';
import '../../../data/services/auth_service.dart';
import '../../../routes/admin_guard.dart';
import '../../../routes/app_pages.dart';
import '../constants/admin_constants.dart';
import '../widgets/admin_nav.dart';
import 'admin_controller.dart';
import '../../../utils/dispose_later.dart';
import '../../../utils/photo_picker.dart';
import '../../../widgets/photo_options_sheet.dart';

/// Admin profile, and the edit form behind it.
class AdminProfileController extends AdminBaseController {
  @override
  int get tabIndex => AdminNav.profile;

  final AuthService _authService = Get.find<AuthService>();
  final TokenStore _tokenStore = Get.find<TokenStore>();

  final user = Rxn<User>();
  final isLoading = false.obs;
  final isSaving = false.obs;

  /// True while the edit form is showing instead of the settings list.
  final isEditing = false.obs;

  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final phoneController = TextEditingController();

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
    isLoading.value = true;
    try {
      final loaded = await _authService.me();
      user.value = loaded;
      // Keep the guard's cache fresh while we are here.
      AdminSession.remember(loaded);
      _fillForm(loaded);
    } on ApiException catch (error) {
      Get.log('Admin profile load failed: $error');
      final cached = AdminSession.current;
      if (cached != null) {
        user.value = cached;
        _fillForm(cached);
      }
    } finally {
      isLoading.value = false;
    }
  }

  void _fillForm(User loaded) {
    nameController.text = loaded.name;
    emailController.text = loaded.email;
    phoneController.text = loaded.phone;
  }

  void startEditing() => isEditing.value = true;

  void stopEditing() {
    isEditing.value = false;
    final current = user.value;
    if (current != null) {
      _fillForm(current);
    }
  }

  Future<void> save() async {
    final current = user.value;
    if (current == null || isSaving.value) return;

    // The admin email is what grants access to this panel, and email/phone
    // are sign-in identities, so only the name is edited here.
    if (emailController.text.trim().toLowerCase() !=
            current.email.toLowerCase() ||
        phoneController.text.trim() != current.phone) {
      _fillForm(current);
      Get.snackbar(
        AdminStrings.errorTitle,
        AdminStrings.identityLocked,
        duration: AdminDurations.snackbar,
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    isSaving.value = true;
    try {
      final data = await adminService.updateProfile({
        'name': nameController.text.trim(),
      });
      final profile = data is Map ? (data['profile'] ?? data) : null;
      if (profile is Map) {
        final updated = User.fromJson(profile.cast<String, dynamic>());
        user.value = updated;
        AdminSession.remember(updated);
      }
      isEditing.value = false;
    } on ApiException catch (error) {
      Get.log('Admin profile update failed: $error');
      Get.snackbar(
        AdminStrings.errorTitle,
        error.message,
        duration: AdminDurations.snackbar,
        snackPosition: SnackPosition.BOTTOM,
      );
    } finally {
      isSaving.value = false;
    }
  }

  final isUploadingPhoto = false.obs;

  /// "Change Picture": straight to the picker when there's no photo yet,
  /// otherwise a choice between a new photo and removing the current one.
  Future<void> changePicture() async {
    if (isUploadingPhoto.value) return;
    if ((user.value?.avatarUrl ?? '').isEmpty) return _pickNewPicture();
    await PhotoOptionsSheet.show(
      onChoose: _pickNewPicture,
      onRemove: _removePicture,
    );
  }

  Future<void> _removePicture() async {
    if (isUploadingPhoto.value) return;
    try {
      isUploadingPhoto.value = true;
      final data = await adminService.removeProfileImage();
      if (data is Map) {
        final updated = User.fromJson(data.cast<String, dynamic>());
        user.value = updated;
        AdminSession.remember(updated);
      }
    } on ApiException catch (error) {
      Get.snackbar(
        AdminStrings.errorTitle,
        error.message,
        duration: AdminDurations.snackbar,
        snackPosition: SnackPosition.BOTTOM,
      );
    } finally {
      isUploadingPhoto.value = false;
    }
  }

  Future<void> _pickNewPicture() async {
    if (isUploadingPhoto.value) return;
    try {
      final picked = await PhotoPicker.pickOne(
        ImageSource.gallery,
        // The server caps photos at 5 MB.
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );
      if (picked == null) return;

      isUploadingPhoto.value = true;
      final data = await adminService.updateProfileImage(picked.path);
      if (data is Map) {
        final updated = User.fromJson(data.cast<String, dynamic>());
        user.value = updated;
        AdminSession.remember(updated);
      }
    } on ApiException catch (error) {
      Get.snackbar(
        AdminStrings.errorTitle,
        error.message,
        duration: AdminDurations.snackbar,
        snackPosition: SnackPosition.BOTTOM,
      );
    } finally {
      isUploadingPhoto.value = false;
    }
  }

  Future<void> logout() async {
    try {
      await _authService.logout();
    } on ApiException catch (error) {
      // The local session is cleared regardless of the API result.
      Get.log('Logout request failed: $error');
      await _tokenStore.clear();
    }
    AdminSession.clear();
    await Get.offAllNamed(Routes.SIGN_IN);
  }
}
