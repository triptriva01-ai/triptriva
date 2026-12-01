import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../widgets/partner/partner_primary_button.dart';
import '../../../widgets/partner/partner_theme.dart';
import '../../../widgets/partner/partner_wordmark.dart';
import '../controllers/partner_start_controller.dart';

/// The partner app's welcome for an account that isn't an approved partner.
class PartnerStartView extends GetView<PartnerStartController> {
  const PartnerStartView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PartnerPalette.white,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, box) => SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: PartnerSizes.pagePadding,
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: box.maxHeight),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 24),
                  const PartnerWordmark(),
                  const SizedBox(height: 40),
                  // Read here, not in _Body.build: Obx only tracks
                  // observables read inside its own builder.
                  Obx(
                    () => _Body(
                      controller: controller,
                      standing: controller.standing.value,
                      reason: controller.rejectionReason.value,
                    ),
                  ),
                  const SizedBox(height: 32),
                  TextButton(
                    onPressed: controller.switchToTraveller,
                    child: const Text(
                      PartnerStartStrings.switchToTraveller,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: PartnerPalette.link,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: controller.logout,
                    child: const Text(
                      PartnerStartStrings.logout,
                      style: TextStyle(
                        color: PartnerPalette.muted,
                        fontSize: 15,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({
    required this.controller,
    required this.standing,
    required this.reason,
  });

  final PartnerStartController controller;
  final PartnerStanding standing;
  final String reason;

  @override
  Widget build(BuildContext context) {
    if (standing == PartnerStanding.checking) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 60),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    final (icon, title, message) = switch (standing) {
      PartnerStanding.pending => (
        Icons.hourglass_top_rounded,
        PartnerStartStrings.pendingTitle,
        PartnerStartStrings.pendingMessage,
      ),
      PartnerStanding.rejected => (
        Icons.edit_note_rounded,
        PartnerStartStrings.rejectedTitle,
        reason.isEmpty
            ? PartnerStartStrings.rejectedMessage
            : PartnerStartStrings.rejectedWithReason(reason),
      ),
      PartnerStanding.offline => (
        Icons.cloud_off_rounded,
        PartnerStartStrings.offlineTitle,
        PartnerStartStrings.offlineMessage,
      ),
      _ => (
        Icons.storefront_rounded,
        PartnerStartStrings.newTitle,
        PartnerStartStrings.newMessage,
      ),
    };

    final (label, action) = switch (standing) {
      PartnerStanding.pending || PartnerStanding.offline => (
        PartnerStartStrings.checkAgain,
        controller.check,
      ),
      PartnerStanding.rejected => (
        PartnerStartStrings.resubmit,
        controller.listBusiness,
      ),
      _ => (PartnerStartStrings.listBusiness, controller.listBusiness),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: ShaderMask(
            blendMode: BlendMode.srcIn,
            shaderCallback: PartnerGradients.prime.createShader,
            child: Icon(icon, size: 96, color: PartnerPalette.white),
          ),
        ),
        const SizedBox(height: 20),
        Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: PartnerPalette.heading,
            fontSize: 22,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: PartnerPalette.body,
            fontSize: 15,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 28),
        PartnerPrimaryButton(
          label: label,
          onPressed: action,
          height: 50,
          expand: true,
        ),
      ],
    );
  }
}

abstract final class PartnerStartStrings {
  static const newTitle = 'List your business on triptriva';
  static const newMessage =
      'Add your stay, houseboat or adventure. Once our team approves it, '
      'guests can find and book it, and you manage everything here.';
  static const listBusiness = 'List your business';
  static const pendingTitle = 'Application in review';
  static const pendingMessage =
      "We're reviewing your business. Once it's approved, this opens your "
      'partner dashboard.';
  static const checkAgain = 'Check again';
  static const rejectedTitle = 'Your application needs changes';
  static const rejectedMessage =
      'Update your business details and submit them again.';
  static String rejectedWithReason(String reason) =>
      'Reason: $reason\nUpdate your business details and submit them again.';
  static const resubmit = 'Update and resubmit';
  static const offlineTitle = "Can't reach triptriva";
  static const offlineMessage = 'Check your internet connection and try again.';
  static const switchToTraveller = 'Want to book trips? Switch to traveller';
  static const logout = 'Log out';
}
