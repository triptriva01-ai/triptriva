import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';

/// Every photo the app picks goes through here, so a blocked camera or photo
/// library shows the user what to do instead of silently doing nothing.
///
/// Picking from the gallery uses the system photo picker (Android 13+ and
/// iOS 14+). It needs no permission: the user chooses the photos and the app
/// only gets those, so it works even when photo access is set to "Don't
/// allow". The camera does need permission.
abstract final class PhotoPicker {
  /// One photo from [source]; null if cancelled or blocked (a blocked
  /// camera or library shows a dialog first).
  static Future<XFile?> pickOne(
    ImageSource source, {
    double? maxWidth,
    double? maxHeight,
    int? imageQuality,
  }) async {
    try {
      return await ImagePicker().pickImage(
        source: source,
        maxWidth: maxWidth,
        maxHeight: maxHeight,
        imageQuality: imageQuality,
      );
    } on PlatformException catch (error) {
      _explain(error, source);
      return null;
    }
  }

  /// Several photos from the gallery; empty if cancelled or blocked.
  static Future<List<XFile>> pickMany({
    double? maxWidth,
    int? imageQuality,
  }) async {
    try {
      return await ImagePicker().pickMultiImage(
        maxWidth: maxWidth,
        imageQuality: imageQuality,
      );
    } on PlatformException catch (error) {
      _explain(error, ImageSource.gallery);
      return const [];
    }
  }

  static void _explain(PlatformException error, ImageSource source) {
    Get.log('Photo picking failed: ${error.code} ${error.message}');
    final camera = source == ImageSource.camera;
    final (title, message, canFix) = switch (error.code) {
      'camera_access_denied' => (
        'Camera access is off',
        'Allow camera access for TripTriva in Settings to take a photo.',
        true,
      ),
      'photo_access_denied' => (
        'Photo access is off',
        'Allow photo access for TripTriva in Settings to choose a photo.',
        true,
      ),
      'no_available_camera' => (
        'No camera found',
        'This device has no camera. Choose a photo from the gallery instead.',
        false,
      ),
      _ => (
        camera ? 'Could not open the camera' : 'Could not open your photos',
        'Please try again.',
        false,
      ),
    };

    Get.dialog(
      AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: Get.back,
            child: Text(canFix ? 'Not now' : 'OK'),
          ),
          if (canFix)
            TextButton(
              onPressed: () {
                Get.back();
                openAppSettings();
              },
              child: const Text('Open Settings'),
            ),
        ],
      ),
    );
  }
}
