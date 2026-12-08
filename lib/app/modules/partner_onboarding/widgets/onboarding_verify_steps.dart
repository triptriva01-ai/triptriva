import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import '../../../widgets/partner/gst_registration_fields.dart';
import '../../../widgets/partner/partner_fields.dart';
import '../../../widgets/partner/partner_primary_button.dart';
import '../../../widgets/partner/partner_theme.dart';
import '../controllers/partner_onboarding_controller.dart';
import 'onboarding_intro_steps.dart';

/// Step 4a — "About you": the name and email shown to guests.
class AboutYouStep extends StatelessWidget {
  const AboutYouStep({required this.controller, super.key});

  final PartnerOnboardingController controller;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const OnboardingStepHeading(title: 'About you'),
        const _FieldLabel(icon: Icons.person_outline, label: "partner's name"),
        const SizedBox(height: 12),
        PartnerTextField(
          hint: 'Your name',
          controller: controller.partnerNameField,
          onChanged: (_) => controller.step.refresh(),
        ),
        const SizedBox(height: 26),
        const _FieldLabel(icon: Icons.mail_outline, label: "partner's mail ID"),
        const SizedBox(height: 12),
        PartnerTextField(
          hint: 'you@example.com',
          controller: controller.partnerEmailField,
          keyboardType: TextInputType.emailAddress,
          onChanged: (_) => controller.step.refresh(),
        ),
      ],
    );
  }
}

/// Step 4b — "Are you registered under GST?" Required: TCS on payouts
/// depends on it. It can be changed later from the Payouts screen.
class GstRegistrationStep extends StatelessWidget {
  const GstRegistrationStep({required this.controller, super.key});

  final PartnerOnboardingController controller;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const OnboardingStepHeading(
          title: 'Are you registered under GST?',
          subtitle: 'You can change this later from Payouts.',
          alignment: CrossAxisAlignment.start,
        ),
        Obx(() {
          // Read so the fields redraw as the GSTIN is typed.
          controller.step.value;
          return GstRegistrationFields(
            registered: controller.gstRegistered.value,
            onRegisteredChanged: controller.setGstRegistered,
            gstin: controller.gstinField,
            onGstinChanged: controller.step.refresh,
            stateCode: controller.gstStateCode.value,
            onStateChanged: controller.setGstState,
            error: controller.gstError,
          );
        }),
      ],
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: PartnerPalette.black),
        const SizedBox(width: 10),
        Text(
          label,
          style: const TextStyle(
            color: PartnerPalette.body,
            fontSize: 18,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

/// Step 4b — "Proof": a checklist of the verifications required before a
/// listing can be published. Each row opens its own sub-screen.
class ProofStep extends StatelessWidget {
  const ProofStep({required this.controller, super.key});

  final PartnerOnboardingController controller;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const OnboardingStepHeading(
          title: 'Proof',
          subtitle: 'Add more details to verify your activity is real',
        ),
        Obx(
          () => Column(
            children: [
              _ProofRow(
                title: 'Add your number',
                description: 'We will sent you an otp to confirm your number.',
                isDone: controller.isPhoneVerified.value,
                onTap: () => controller.goTo(OnboardingStep.phoneEntry),
              ),
              const SizedBox(height: 70),
              _ProofRow(
                title: 'Verify your PAN',
                description: controller.verifiedPan.value.isNotEmpty
                    ? 'PAN ${_maskPan(controller.verifiedPan.value)} verified'
                          '${controller.verifiedPanName.value.isEmpty ? '' : ' · ${controller.verifiedPanName.value}'}'
                    : controller.unverifiedPan.value.isNotEmpty
                    ? 'PAN ${_maskPan(controller.unverifiedPan.value)} saved '
                          '· our team will check it'
                    : 'Checked instantly with the Income Tax Department. '
                          'Required to publish your listing.',
                isDone: controller.isPanDone,
                onTap: () => controller.goTo(OnboardingStep.panEntry),
              ),
              const SizedBox(height: 70),
              _ProofRow(
                title: 'Verify your Aadhaar',
                description: controller.isAadhaarVerified
                    ? 'Aadhaar ${controller.aadhaarMasked.value} verified'
                          '${controller.aadhaarName.value.isEmpty ? '' : ' · ${controller.aadhaarName.value}'}'
                    : controller.isIdentityVerified.value
                    ? 'Another ID uploaded · our team will review it'
                    : "Share it securely through DigiLocker to confirm you're "
                          'really you. Required to publish your listing.',
                isDone: controller.isIdentityVerified.value,
                onTap: () => controller.goTo(OnboardingStep.aadhaarEntry),
              ),
              const SizedBox(height: 70),
              _ProofRow(
                title: 'Verify your licence',
                description:
                    'Share your licence of your activity to verify its a real '
                    'activity and is required to publish your listing.',
                isDone: controller.isLicenceVerified.value,
                onTap: controller.openLicenceCapture,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// "ABCDE1234F" → "ABCDE****F": enough to recognise, not to copy.
String _maskPan(String pan) =>
    pan.length == 10 ? '${pan.substring(0, 5)}****${pan.substring(9)}' : pan;

class _ProofRow extends StatelessWidget {
  const _ProofRow({
    required this.title,
    required this.description,
    required this.isDone,
    required this.onTap,
  });

  final String title;
  final String description;
  final bool isDone;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: PartnerPalette.black,
                    fontSize: 20,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              if (isDone)
                Container(
                  width: 30,
                  height: 30,
                  decoration: const BoxDecoration(
                    gradient: PartnerGradients.prime,
                    shape: BoxShape.circle,
                  ),
                  foregroundDecoration: BoxDecoration(
                    color: PartnerPalette.white.withValues(alpha: 0.7),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check,
                    size: 16,
                    color: PartnerPalette.black,
                  ),
                )
              else
                const Icon(
                  Icons.chevron_right,
                  size: 24,
                  color: PartnerPalette.mutedStrong,
                ),
            ],
          ),
          const SizedBox(height: 16),
          Text(description, style: PartnerStyle.rowCaption),
        ],
      ),
    );
  }
}

/// Step 4b-i — "Add your number", with the OTP field underneath once a code
/// has been sent.
class PhoneEntryStep extends StatelessWidget {
  const PhoneEntryStep({required this.controller, super.key});

  final PartnerOnboardingController controller;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const OnboardingStepHeading(
          title: 'Add your number',
          subtitle: 'We will sent you an otp to confirm your number.',
          alignment: CrossAxisAlignment.start,
        ),
        Container(
          constraints: const BoxConstraints(minHeight: 60),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          decoration: PartnerDecoration.field(radius: 68),
          child: Row(
            children: [
              Obx(
                () => Text(
                  controller.dialCode.value,
                  style: const TextStyle(
                    color: PartnerPalette.black,
                    fontSize: 20,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              const Icon(
                Icons.keyboard_arrow_down,
                size: 16,
                color: PartnerPalette.mutedStrong,
              ),
              const SizedBox(width: 20),
              Container(width: 1, height: 40, color: PartnerPalette.border),
              const SizedBox(width: 20),
              Expanded(
                child: TextField(
                  controller: controller.phoneNumber,
                  keyboardType: TextInputType.phone,
                  onChanged: (_) => controller.onPhoneChanged(),
                  style: PartnerStyle.fieldValue.copyWith(fontSize: 20),
                  decoration: const InputDecoration(
                    isDense: true,
                    border: InputBorder.none,
                    hintText: '000 000 0000',
                    hintStyle: PartnerStyle.fieldLabel,
                  ),
                ),
              ),
            ],
          ),
        ),
        Obx(() {
          final sent = controller.isOtpSent.value;
          final error = controller.otpError.value;
          final devCode = controller.otpDevCode.value;
          final wait = controller.secondsUntilResend.value;
          final busy =
              controller.isSendingOtp.value || controller.isVerifyingOtp.value;
          // Read so the button re-evaluates as the number is typed.
          controller.step.value;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (sent) ...[
                const SizedBox(height: 30),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 20,
                  ),
                  decoration: PartnerDecoration.card(
                    border: PartnerPalette.border,
                  ),
                  child: TextField(
                    controller: controller.phoneCode,
                    autofocus: true,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    textAlign: TextAlign.center,
                    onChanged: (value) {
                      controller.otpError.value = '';
                      controller.step.refresh();
                      // Six digits is the whole code — submit straight away.
                      if (value.length == 6) controller.verifyPhoneOtp();
                    },
                    style: const TextStyle(fontSize: 24, letterSpacing: 12),
                    decoration: const InputDecoration(
                      counterText: '',
                      border: InputBorder.none,
                      hintText: '••••••',
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        devCode == null ? '' : 'Dev code: $devCode',
                        style: PartnerStyle.rowCaption,
                      ),
                    ),
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: controller.canSendOtp
                          ? controller.sendPhoneOtp
                          : null,
                      child: Text(
                        wait > 0 ? 'Resend in ${wait}s' : 'Resend OTP',
                        style: PartnerStyle.rowCaption.copyWith(
                          color: wait > 0
                              ? PartnerPalette.mutedStrong
                              : PartnerPalette.black,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              if (error.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text(
                  error,
                  style: const TextStyle(
                    color: PartnerPalette.danger,
                    fontSize: 14,
                  ),
                ),
              ],
              const SizedBox(height: 30),
              SizedBox(
                width: double.infinity,
                child: PartnerPrimaryButton(
                  label: busy
                      ? (sent ? 'Verifying…' : 'Sending…')
                      : (sent ? 'Verify' : 'Send OTP'),
                  expand: true,
                  onPressed: busy
                      ? null
                      : sent
                      ? (controller.phoneCode.text.length == 6
                            ? controller.verifyPhoneOtp
                            : null)
                      : (controller.canSendOtp
                            ? controller.sendPhoneOtp
                            : null),
                ),
              ),
            ],
          );
        }),
      ],
    );
  }
}

/// Step 4b-ii — "Verifying your identity": pick which document to upload.
class IdentityTypeStep extends StatelessWidget {
  const IdentityTypeStep({required this.controller, super.key});

  final PartnerOnboardingController controller;

  static const _icons = [
    Icons.badge_outlined,
    Icons.book_outlined,
    Icons.how_to_vote_outlined,
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const OnboardingStepHeading(
          title: 'Use another ID',
          alignment: CrossAxisAlignment.start,
        ),
        const Text(
          "If you'd rather not use Aadhaar, upload a photo of one of these. "
          'Our team will review it, and it is never shared with other '
          'partners or guests.',
          style: TextStyle(color: PartnerPalette.black, fontSize: 18),
        ),
        const SizedBox(height: 20),
        for (
          var index = 0;
          index < PartnerOnboardingController.identityDocuments.length;
          index++
        ) ...[
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => controller.selectDocument(index),
            child: Container(
              constraints: const BoxConstraints(minHeight: 80),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              decoration: PartnerDecoration.field(),
              child: Row(
                children: [
                  Icon(_icons[index], size: 30, color: PartnerPalette.black),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      PartnerOnboardingController.identityDocuments[index],
                      style: const TextStyle(
                        color: PartnerPalette.black,
                        fontSize: 20,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right,
                    color: PartnerPalette.mutedStrong,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
        ],
      ],
    );
  }
}

/// Step 4b-ii (PAN) — checked with the Income Tax Department through the
/// server (Cashfree Secure ID): number, name and date of birth as printed.
class PanEntryStep extends StatelessWidget {
  const PanEntryStep({required this.controller, super.key});

  final PartnerOnboardingController controller;

  static const notice =
      'We check your PAN with the Income Tax Department. We keep your PAN '
      'and the name on it to verify you and for tax on your payouts. Your '
      'date of birth is only used for this check and is not stored.';

  Future<void> _pickDate(BuildContext context) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate:
          controller.panDateOfBirth.value ??
          DateTime(now.year - 30, now.month, now.day),
      firstDate: DateTime(1900),
      lastDate: now,
      helpText: 'Date of birth on your PAN',
    );
    if (picked != null) controller.setPanDateOfBirth(picked);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const OnboardingStepHeading(
          title: 'Verify your PAN',
          subtitle: 'Enter the details exactly as printed on your PAN card.',
          alignment: CrossAxisAlignment.start,
        ),
        Obx(
          () => controller.verifiedPan.value.isEmpty
              ? const SizedBox.shrink()
              : Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Text(
                    'Verified: ${_maskPan(controller.verifiedPan.value)}. '
                    'Enter another PAN only to replace it.',
                    style: PartnerStyle.rowCaption,
                  ),
                ),
        ),
        PartnerTextField(
          hint: 'ABCDE1234F',
          label: 'PAN',
          controller: controller.panNumber,
          maxLength: 10,
          textCapitalization: TextCapitalization.characters,
          onChanged: (_) => controller.onPanChanged(),
        ),
        const SizedBox(height: 16),
        PartnerTextField(
          hint: 'Name on your PAN card',
          label: 'Name',
          controller: controller.panName,
          textCapitalization: TextCapitalization.words,
          onChanged: (_) => controller.onPanChanged(),
        ),
        const SizedBox(height: 16),
        Obx(() {
          final date = controller.panDateOfBirth.value;
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => _pickDate(context),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              decoration: PartnerDecoration.field(),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'Date of birth (or of incorporation, for a business)',
                          style: TextStyle(
                            color: PartnerPalette.muted,
                            fontSize: 13,
                            fontWeight: FontWeight.w300,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          date == null
                              ? 'Select a date'
                              : '${date.day.toString().padLeft(2, '0')}/'
                                    '${date.month.toString().padLeft(2, '0')}/'
                                    '${date.year}',
                          style: date == null
                              ? PartnerStyle.fieldLabel
                              : PartnerStyle.fieldValue,
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.calendar_today_outlined,
                    size: 20,
                    color: PartnerPalette.mutedStrong,
                  ),
                ],
              ),
            ),
          );
        }),
        const SizedBox(height: 16),
        const Text(
          notice,
          style: TextStyle(
            color: PartnerPalette.bodyDark,
            fontSize: 13,
            height: 1.4,
          ),
        ),
        Obx(() {
          final error = controller.panError.value;
          final busy = controller.isVerifyingPan.value;
          final available = controller.panCheckAvailable.value;
          // Read so the button re-evaluates as fields are typed.
          controller.step.value;
          controller.panDateOfBirth.value;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (error.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text(
                  error,
                  style: const TextStyle(
                    color: PartnerPalette.danger,
                    fontSize: 14,
                  ),
                ),
              ],
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: PartnerPrimaryButton(
                  label: busy
                      ? 'Verifying…'
                      : available
                      ? 'Verify PAN'
                      : 'Save PAN',
                  expand: true,
                  onPressed: controller.canVerifyPan
                      ? controller.verifyPan
                      : null,
                ),
              ),
            ],
          );
        }),
      ],
    );
  }
}

/// Step 4b-iii — Aadhaar through DigiLocker. The partner signs in there and
/// agrees to share it; the app collects the result when they come back.
/// Partners who'd rather not use Aadhaar upload another ID instead.
class AadhaarEntryStep extends StatelessWidget {
  const AadhaarEntryStep({required this.controller, super.key});

  final PartnerOnboardingController controller;

  static const notice =
      'You will sign in to DigiLocker (a Government of India service) and '
      'choose to share your Aadhaar with TripTriva. We keep only the last 4 '
      'digits and your name, to confirm who you are. Your full Aadhaar '
      'number, address, photo and date of birth are not stored.';

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final verified = controller.isAadhaarVerified;
      final available = controller.aadhaarCheckAvailable.value;
      final starting = controller.isStartingAadhaar.value;
      final awaiting = controller.isAwaitingAadhaar.value;
      final error = controller.aadhaarError.value;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const OnboardingStepHeading(
            title: 'Verify your Aadhaar',
            subtitle: 'Securely through DigiLocker — no photo needed.',
            alignment: CrossAxisAlignment.start,
          ),
          if (verified) ...[
            Text(
              'Aadhaar ${controller.aadhaarMasked.value} verified'
              '${controller.aadhaarName.value.isEmpty ? '' : '\n${controller.aadhaarName.value}'}',
              style: const TextStyle(
                color: PartnerPalette.black,
                fontSize: 18,
                fontWeight: FontWeight.w500,
              ),
            ),
          ] else ...[
            const Text(
              notice,
              style: TextStyle(
                color: PartnerPalette.bodyDark,
                fontSize: 14,
                height: 1.45,
              ),
            ),
            if (error.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text(
                error,
                style: const TextStyle(
                  color: PartnerPalette.danger,
                  fontSize: 14,
                ),
              ),
            ],
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: PartnerPrimaryButton(
                label: starting
                    ? 'Opening DigiLocker…'
                    : 'Continue to DigiLocker',
                expand: true,
                leading: const Icon(
                  Icons.verified_user_outlined,
                  size: 20,
                  color: PartnerPalette.white,
                ),
                onPressed: available && !starting
                    ? controller.startAadhaar
                    : null,
              ),
            ),
            if (awaiting) ...[
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: PartnerPrimaryButton(
                  label: "I've shared it in DigiLocker",
                  expand: true,
                  onPressed: controller.checkAadhaar,
                ),
              ),
            ],
          ],
          const SizedBox(height: 28),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: controller.useAnotherId,
            child: Text(
              verified
                  ? 'Use another ID instead'
                  : "Don't want to use Aadhaar? Upload another ID instead",
              style: PartnerStyle.rowCaption.copyWith(
                color: PartnerPalette.black,
                fontWeight: FontWeight.w600,
                decoration: TextDecoration.underline,
              ),
            ),
          ),
        ],
      );
    });
  }
}

/// Step 4b-iv — "Capture the front side" of the chosen document, or of the
/// activity licence when reached from "Verify your licence".
class IdentityCaptureStep extends StatelessWidget {
  const IdentityCaptureStep({required this.controller, super.key});

  final PartnerOnboardingController controller;

  Future<void> _pick(ImageSource source) async {
    final file = await ImagePicker().pickImage(
      source: source,
      maxWidth: 2000,
      imageQuality: 85,
    );
    if (file != null) {
      await controller.uploadDocument(file.path);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final index = controller.selectedDocument.value;
      final isLicence = controller.capturingLicence.value;
      final preview = controller.capturedPreviewPath.value;
      final busy = controller.isUploadingDocument.value;
      final agreed = controller.documentConsent.value;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          OnboardingStepHeading(
            title: isLicence
                ? 'Activity licence'
                : index == null
                ? 'Capture your document'
                : PartnerOnboardingController.identityDocuments[index],
            subtitle: 'Capture the front side',
            alignment: CrossAxisAlignment.start,
          ),
          Container(
            height: 240,
            width: double.infinity,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: PartnerPalette.black,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (preview.isNotEmpty)
                  Image.file(File(preview), fit: BoxFit.cover)
                else
                  const Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.crop_free,
                        size: 80,
                        color: PartnerPalette.white,
                      ),
                      SizedBox(height: 20),
                      Text(
                        'Capture the front side',
                        style: TextStyle(
                          color: PartnerPalette.white,
                          fontSize: 20,
                        ),
                      ),
                    ],
                  ),
                if (busy)
                  const ColoredBox(
                    color: Color(0x88000000),
                    child: Center(
                      child: CircularProgressIndicator(
                        color: PartnerPalette.white,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          DocumentConsentBox(
            agreed: agreed,
            onChanged: (value) => controller.documentConsent.value = value,
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: PartnerPrimaryButton(
              label: 'Take a photo',
              expand: true,
              leading: const Icon(
                Icons.photo_camera_outlined,
                size: 20,
                color: PartnerPalette.white,
              ),
              onPressed: busy || !agreed
                  ? null
                  : () => _pick(ImageSource.camera),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: PartnerPrimaryButton(
              label: 'Upload from the gallery',
              expand: true,
              leading: const Icon(
                Icons.photo_library_outlined,
                size: 20,
                color: PartnerPalette.white,
              ),
              onPressed: busy || !agreed
                  ? null
                  : () => _pick(ImageSource.gallery),
            ),
          ),
        ],
      );
    });
  }
}

/// Plain-language notice plus an unticked box: consent under the DPDP Act
/// has to be informed and given by a clear action, never pre-ticked.
class DocumentConsentBox extends StatelessWidget {
  const DocumentConsentBox({
    required this.agreed,
    required this.onChanged,
    super.key,
  });

  static const notice =
      'We use this photo only to verify you and your business. It is stored '
      'privately, only the TripTriva team can open it, and it is deleted when '
      'you delete your account. Please do not upload Aadhaar.';
  static const agreement =
      'I agree to TripTriva keeping my ID and licence photos for verification.';

  final bool agreed;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          notice,
          style: TextStyle(
            color: PartnerPalette.bodyDark,
            fontSize: 13,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 6),
        InkWell(
          onTap: () => onChanged(!agreed),
          borderRadius: BorderRadius.circular(8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Checkbox(
                value: agreed,
                onChanged: (value) => onChanged(value ?? false),
                activeColor: PartnerPalette.green,
              ),
              const Expanded(
                child: Padding(
                  padding: EdgeInsets.only(top: 12),
                  child: Text(
                    agreement,
                    style: TextStyle(
                      color: PartnerPalette.black,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      height: 1.35,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
