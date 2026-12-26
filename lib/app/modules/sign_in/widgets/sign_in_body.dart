import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../data/services/app_mode.dart';
import '../../../routes/app_pages.dart';
import '../../legal/legal_document.dart';
import '../../../widgets/partner/partner_wordmark.dart';

import '../constants/sign_in_constants.dart';
import '../controllers/sign_in_controller.dart';
import 'identifier_field.dart';
import 'or_divider.dart';
import 'primary_gradient_button.dart';
import 'social_sign_in_buttons.dart';
import 'welcome_logo.dart';

class SignInBody extends StatelessWidget {
  const SignInBody({required this.controller, super.key});

  final SignInController controller;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final height = constraints.maxHeight;

          return SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: height),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: SignInSizes.pagePadding,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(height: height * SignInSizes.topSpacingFactor),
                    Obx(
                      () => AnimatedSwitcher(
                        duration: SignInDurations.sideSwitch,
                        child: controller.isPartner
                            ? const Column(
                                key: ValueKey(AppSide.partner),
                                children: [
                                  Text(
                                    SignInStrings.welcome,
                                    style: SignInStyle.welcome,
                                  ),
                                  SizedBox(
                                    height: SignInSizes.welcomeToWordmark,
                                  ),
                                  PartnerWordmark(
                                    fontSize: SignInSizes.wordmarkFontSize,
                                  ),
                                ],
                              )
                            : const WelcomeLogo(
                                key: ValueKey(AppSide.traveller),
                              ),
                      ),
                    ),
                    SizedBox(height: height * SignInSizes.logoToFormFactor),
                    Obx(
                      () => Text(
                        controller.isPartner
                            ? SignInStrings.partnerLoginTitle
                            : SignInStrings.loginTitle,
                        textAlign: TextAlign.center,
                        style: SignInStyle.title,
                      ),
                    ),
                    const SizedBox(height: SignInSizes.titleToForm),
                    IdentifierField(controller: controller),
                    const SizedBox(height: SignInSizes.fieldToButton),
                    PrimaryGradientButton(
                      label: SignInStrings.continueButton,
                      onTap: controller.submit,
                    ),
                    const SizedBox(height: SignInSizes.buttonToDivider),
                    const OrDivider(),
                    const SizedBox(height: SignInSizes.dividerToSocial),
                    SocialSignInButtons(controller: controller),
                    const SizedBox(height: SignInSizes.socialToSideLink),
                    SideSwitchLink(controller: controller),
                    TermsNotice(controller: controller),
                    SizedBox(height: height * SignInSizes.bottomSpacingFactor),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// "Have a business? Login as partner" under the sign-in options, and the
/// way back on the partner login. Switching keeps whatever was typed; only
/// where the app lands afterwards changes.
class SideSwitchLink extends StatelessWidget {
  const SideSwitchLink({required this.controller, super.key});

  final SignInController controller;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final partner = controller.isPartner;
      final (prompt, action, target) = partner
          ? (
              SignInStrings.travellerPrompt,
              SignInStrings.travellerAction,
              AppSide.traveller,
            )
          : (
              SignInStrings.partnerPrompt,
              SignInStrings.partnerAction,
              AppSide.partner,
            );
      return Center(
        child: Semantics(
          button: true,
          label: '$prompt $action',
          excludeSemantics: true,
          child: InkWell(
            onTap: () => controller.chooseSide(target),
            borderRadius: BorderRadius.circular(SignInSizes.buttonRadius),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(text: '$prompt ', style: SignInStyle.sidePrompt),
                    TextSpan(text: action, style: SignInStyle.sideAction),
                  ],
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      );
    });
  }
}

/// "[ ] I agree to the Terms & Conditions and Privacy Policy" — the
/// documents for the side being signed in to, each one tap away. Nothing
/// signs in until the box is ticked (SignInController checks it).
class TermsNotice extends StatelessWidget {
  const TermsNotice({required this.controller, super.key});

  final SignInController controller;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final partner = controller.isPartner;
      final accepted = controller.acceptedTerms.value;
      final terms = partner
          ? SignInStrings.partnerTermsLink
          : SignInStrings.termsLink;
      final privacy = partner
          ? SignInStrings.partnerPrivacyLink
          : SignInStrings.privacyLink;

      return Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Semantics(
            label: '${SignInStrings.termsPrompt} $terms '
                '${SignInStrings.termsAnd} $privacy',
            checked: accepted,
            child: Checkbox(
              value: accepted,
              onChanged: controller.toggleTerms,
              activeColor: SignInPalette.wordmark,
              materialTapTargetSize: MaterialTapTargetSize.padded,
            ),
          ),
          Expanded(
            child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                GestureDetector(
                  onTap: controller.toggleTerms,
                  child: const Text(
                    '${SignInStrings.termsPrompt} ',
                    style: SignInStyle.terms,
                  ),
                ),
                _DocLink(
                  label: terms,
                  doc: LegalDoc.termsFor(partner: partner),
                ),
                const Text(
                  ' ${SignInStrings.termsAnd} ',
                  style: SignInStyle.terms,
                ),
                _DocLink(
                  label: privacy,
                  doc: LegalDoc.privacyFor(partner: partner),
                ),
              ],
            ),
          ),
        ],
      );
    });
  }
}

/// An underlined document name that opens it in the legal reader.
class _DocLink extends StatelessWidget {
  const _DocLink({required this.label, required this.doc});

  final String label;
  final LegalDoc doc;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      link: true,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: () => Get.toNamed(Routes.LEGAL, arguments: doc),
        borderRadius: BorderRadius.circular(4),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Text(
            label,
            style: SignInStyle.terms.merge(SignInStyle.termsLink),
          ),
        ),
      ),
    );
  }
}
