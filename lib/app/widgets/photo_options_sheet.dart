import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// The choices behind "Change Picture" once a profile photo is set: pick a
/// new one, or remove the current one.
abstract final class PhotoOptionsSheet {
  static Future<void> show({
    required Future<void> Function() onChoose,
    required Future<void> Function() onRemove,
  }) async {
    final choice = await Get.bottomSheet<String>(
      SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose a new photo'),
              onTap: () => Get.back(result: 'choose'),
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline, color: Colors.red),
              title: const Text(
                'Remove photo',
                style: TextStyle(color: Colors.red),
              ),
              onTap: () => Get.back(result: 'remove'),
            ),
          ],
        ),
      ),
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
    );
    if (choice == 'choose') await onChoose();
    if (choice == 'remove') await onRemove();
  }
}
