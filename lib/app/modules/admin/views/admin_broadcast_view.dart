import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../constants/admin_constants.dart';
import '../controllers/admin_broadcast_controller.dart';
import '../widgets/admin_shell.dart';

/// Admin — compose an offer or announcement for app users.
class AdminBroadcastView extends GetView<AdminBroadcastController> {
  const AdminBroadcastView({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => AdminShell(
        title: AdminStrings.broadcast,
        currentIndex: controller.currentTab.value,
        onTabSelected: controller.onTabSelected,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AdminSizes.pagePadding,
            16,
            AdminSizes.pagePadding,
            AdminSizes.listBottomPadding,
          ),
          children: [
            const Text(AdminStrings.broadcastWho, style: AdminStyle.fieldLabel),
            const SizedBox(height: 8),
            Obx(
              () => AdminFilterChips(
                labels: AdminBroadcastController.audiences,
                selectedIndex: controller.audience.value,
                onSelected: (i) => controller.audience.value = i,
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              AdminStrings.broadcastKind,
              style: AdminStyle.fieldLabel,
            ),
            const SizedBox(height: 8),
            Obx(
              () => AdminFilterChips(
                labels: AdminBroadcastController.kinds,
                selectedIndex: controller.kind.value,
                onSelected: (i) => controller.kind.value = i,
              ),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: controller.title,
              maxLength: 120,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: AdminStrings.broadcastTitle,
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller.message,
              maxLength: 1000,
              minLines: 4,
              maxLines: 8,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: AdminStrings.broadcastMessage,
                alignLabelWithHint: true,
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller.link,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(
                labelText: AdminStrings.broadcastLink,
                hintText: AdminStrings.broadcastLinkHint,
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 24),
            Obx(
              () => FilledButton.icon(
                onPressed: controller.isSending.value ? null : controller.send,
                icon: controller.isSending.value
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.send),
                label: const Text(AdminStrings.broadcastSend),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
