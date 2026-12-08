import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../data/models/user.dart';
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
            Obx(
              () => controller.isOnePerson
                  ? Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: _RecipientPicker(controller: controller),
                    )
                  : const SizedBox.shrink(),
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

/// "One person": the chosen user, or a search box with matches under it.
class _RecipientPicker extends StatelessWidget {
  const _RecipientPicker({required this.controller});

  final AdminBroadcastController controller;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final picked = controller.recipient.value;
      if (picked != null) {
        return Card(
          margin: EdgeInsets.zero,
          child: ListTile(
            leading: _Avatar(user: picked),
            title: Text(AdminBroadcastController.nameOf(picked)),
            subtitle: Text(_details(picked)),
            trailing: TextButton(
              onPressed: controller.clearRecipient,
              child: const Text(AdminStrings.broadcastChange),
            ),
          ),
        );
      }

      final matches = controller.matches;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: controller.search,
            onChanged: controller.onQueryChanged,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              labelText: AdminStrings.broadcastFindPerson,
              prefixIcon: const Icon(Icons.search),
              suffixIcon: controller.isSearching.value
                  ? const Padding(
                      padding: EdgeInsets.all(14),
                      child: SizedBox.square(
                        dimension: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    )
                  : null,
              border: const OutlineInputBorder(),
            ),
          ),
          if (matches.isEmpty &&
              !controller.isSearching.value &&
              controller.query.value.length >= 2)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(
                AdminStrings.broadcastNoMatch,
                style: AdminStyle.cardMeta,
              ),
            ),
          for (final user in matches)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: _Avatar(user: user),
              title: Text(AdminBroadcastController.nameOf(user)),
              subtitle: Text(_details(user)),
              onTap: () => controller.choose(user),
            ),
        ],
      );
    });
  }

  static String _details(User user) => [
    user.isPartner ? AdminStrings.rolePartner : AdminStrings.roleTraveller,
    if (user.email.isNotEmpty) user.email,
    if (user.phone.isNotEmpty) user.phone,
  ].join(' · ');
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.user});

  final User user;

  @override
  Widget build(BuildContext context) {
    final url = user.avatarUrl;
    final name = AdminBroadcastController.nameOf(user);
    return CircleAvatar(
      backgroundImage: url != null && url.isNotEmpty ? NetworkImage(url) : null,
      child: url != null && url.isNotEmpty
          ? null
          : Text(name.isEmpty ? '?' : name.characters.first.toUpperCase()),
    );
  }
}
