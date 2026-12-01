import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../widgets/partner/partner_theme.dart';
import '../constants/data_privacy_constants.dart';
import '../controllers/data_privacy_controller.dart';
import '../widgets/settings_widgets.dart';

/// Profile → Data Control & Privacy.
class DataPrivacyView extends GetView<DataPrivacyController> {
  const DataPrivacyView({super.key});

  @override
  Widget build(BuildContext context) {
    return SettingsPage(
      title: DataPrivacyStrings.title,
      onBack: controller.goBack,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          PartnerSizes.pagePadding,
          0,
          PartnerSizes.pagePadding,
          32,
        ),
        children: [
          SettingsTile(
            title: DataPrivacyStrings.terms,
            leading: const _Icon(Icons.description_outlined),
            trailing: const _Chevron(open: true),
            onTap: controller.openTerms,
          ),
          const SizedBox(height: 12),
          SettingsTile(
            title: DataPrivacyStrings.privacyPolicy,
            leading: const _Icon(Icons.policy_outlined),
            trailing: const _Chevron(open: true),
            onTap: controller.openPrivacyPolicy,
          ),
          const SizedBox(height: 12),
          SettingsTile(
            title: DataPrivacyStrings.deleteAccount,
            caption: DataPrivacyStrings.deleteCaption,
            leading: const _Icon(
              Icons.delete_forever_outlined,
              color: PartnerPalette.danger,
            ),
            trailing: const _Chevron(),
            onTap: controller.startDeletion,
          ),
        ],
      ),
    );
  }
}

/// The confirmation step: what goes, what stays, and typing DELETE.
class DeleteAccountView extends GetView<DataPrivacyController> {
  const DeleteAccountView({super.key});

  @override
  Widget build(BuildContext context) {
    return SettingsPage(
      title: DataPrivacyStrings.deleteTitle,
      onBack: controller.goBack,
      bottom: Padding(
        padding: const EdgeInsets.fromLTRB(
          PartnerSizes.pagePadding,
          8,
          PartnerSizes.pagePadding,
          16,
        ),
        child: Obx(
          () => _DangerButton(
            label: DataPrivacyStrings.confirmButton,
            onPressed: controller.canConfirmDelete
                ? controller.confirmDeletion
                : null,
          ),
        ),
      ),
      child: ListView(
        padding: const EdgeInsets.symmetric(
          horizontal: PartnerSizes.pagePadding,
        ),
        children: [
          const Icon(
            Icons.warning_amber_rounded,
            size: 56,
            color: PartnerPalette.danger,
          ),
          const SizedBox(height: 12),
          const Text(
            DataPrivacyStrings.deleteHeading,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: PartnerPalette.heading,
            ),
          ),
          const _Heading(DataPrivacyStrings.willDelete),
          for (final item in DataPrivacyStrings.deletedItems)
            _Bullet(item, icon: Icons.remove_circle_outline),
          const _Heading(DataPrivacyStrings.willKeep),
          for (final item in DataPrivacyStrings.keptItems)
            _Bullet(item, icon: Icons.inventory_2_outlined),
          const SizedBox(height: 16),
          const Text(
            DataPrivacyStrings.cantUndo,
            style: TextStyle(
              fontSize: 14,
              height: 1.4,
              color: PartnerPalette.bodyDark,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
            decoration: PartnerDecoration.field(),
            child: TextField(
              controller: controller.confirmation,
              textCapitalization: TextCapitalization.characters,
              autocorrect: false,
              enableSuggestions: false,
              style: PartnerStyle.fieldValue,
              decoration: const InputDecoration(
                border: InputBorder.none,
                hintText: DataPrivacyStrings.confirmHint,
              ),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 26, bottom: 12),
      child: Semantics(
        header: true,
        child: Text(text, style: PartnerStyle.cardTitle),
      ),
    );
  }
}

class _Icon extends StatelessWidget {
  const _Icon(this.icon, {this.color = PartnerPalette.headingDark});

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => Icon(icon, color: color, size: 26);
}

class _Chevron extends StatelessWidget {
  const _Chevron({this.open = false});

  /// An outward arrow for links that leave the app.
  final bool open;

  @override
  Widget build(BuildContext context) => Icon(
    open ? Icons.open_in_new : Icons.chevron_right,
    color: PartnerPalette.muted,
    size: open ? 20 : 26,
  );
}

class _Bullet extends StatelessWidget {
  const _Bullet(this.text, {required this.icon});

  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: PartnerPalette.body),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 14,
                height: 1.4,
                color: PartnerPalette.body,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Solid red, so the destructive step never looks like the brand's
/// ordinary "go ahead" button.
class _DangerButton extends StatelessWidget {
  const _DangerButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 50,
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: PartnerPalette.danger,
          disabledBackgroundColor: PartnerPalette.disabled,
          shape: const StadiumBorder(),
        ),
        child: Text(
          label,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}
