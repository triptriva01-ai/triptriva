import 'dart:io';

import 'package:get/get.dart';

import '../../../data/constants/google_auth_config.dart';
import '../../../data/providers/api_exception.dart';
import '../../../data/services/app_mode.dart';
import '../../../data/services/apple_auth_service.dart';
import '../../../data/services/auth_service.dart';
import '../../../data/services/google_auth_service.dart';
import '../../../data/services/legal_consent.dart';
import '../../../modules/otp_verification/controllers/otp_controller.dart';
import '../../../routes/admin_guard.dart';
import '../../../routes/app_pages.dart';
import '../../../routes/landing.dart';
import '../constants/sign_in_constants.dart';

class SignInController extends GetxController {
  static final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  static final _phonePattern = RegExp(r'^\+?\d{10,15}$');

  final GoogleAuthService _googleAuth = Get.find<GoogleAuthService>();
  final AppleAuthService _appleAuth = Get.find<AppleAuthService>();
  final AuthService _authService = Get.find<AuthService>();

  /// What has been typed: a phone number or an email address. The field
  /// widget owns the TextEditingController.
  final identifier = ''.obs;
  final isGoogleLoading = false.obs;
  final isAppleLoading = false.obs;
  final isSubmitting = false.obs;

  /// The "I agree to the Terms & Conditions and Privacy Policy" box. Every
  /// way of signing in waits for it. Always starts unticked: a phone can be
  /// shared, so whoever signs in agrees for themselves. The tick is still
  /// saved (LegalConsent) so it can be recorded against the account.
  final acceptedTerms = false.obs;

  void toggleTerms([bool? value]) {
    acceptedTerms.value = value ?? !acceptedTerms.value;
    LegalConsent.set(side, acceptedTerms.value);
  }

  /// True when the box is ticked; otherwise says why nothing happened.
  bool _checkTerms() {
    if (acceptedTerms.value) {
      return true;
    }
    Get.snackbar(
      SignInStrings.acceptTermsTitle,
      isPartner
          ? SignInStrings.acceptPartnerTermsMessage
          : SignInStrings.acceptTermsMessage,
      duration: SignInDurations.snackbar,
      snackPosition: SnackPosition.BOTTOM,
    );
    return false;
  }

  /// Traveller or partner login. Starts on the side last used, so a partner
  /// who signed out comes back to the partner login.
  AppSide get side => AppMode.side.value;
  bool get isPartner => side == AppSide.partner;

  /// The switch on the login screen. Saved straight away: whichever side
  /// someone signs in on is where the app opens from then on.
  /// Partners agree to different documents, so switching sides clears the
  /// box.
  void chooseSide(AppSide value) {
    acceptedTerms.value = false;
    AppMode.set(value);
  }

  bool get canContinue {
    final value = identifier.value.trim();
    if (value.isEmpty) {
      return false;
    }
    return _emailPattern.hasMatch(value) ||
        _phonePattern.hasMatch(value.replaceAll(' ', ''));
  }

  void onIdentifierChanged(String value) => identifier.value = value;

  /// Requests a one-time code, then hands off to the verification screen.
  Future<void> submit() async {
    if (!_checkTerms()) {
      return;
    }
    if (!canContinue) {
      Get.snackbar(
        SignInStrings.invalidIdentifierTitle,
        SignInStrings.invalidIdentifierMessage,
        duration: SignInDurations.snackbar,
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }
    if (isSubmitting.value) {
      return;
    }

    isSubmitting.value = true;
    final value = identifier.value.trim();

    try {
      final result = await _authService.requestOtp(value);

      await Get.toNamed(
        Routes.OTP,
        arguments: OtpArgs(
          identifier: value,
          resendAfterSeconds:
              (result['resendAfterSeconds'] as num?)?.toInt() ?? 60,
        ),
      );
    } on ApiException catch (error) {
      _error(error.message);
    } on SocketException catch (error, stackTrace) {
      Get.log('OTP request: socket failure: $error\n$stackTrace');
      _error(SignInStrings.backendUnreachable);
    } catch (error, stackTrace) {
      Get.log('OTP request failed: $error\n$stackTrace');
      _error('$error');
    } finally {
      isSubmitting.value = false;
    }
  }

  /// Google sign-in: get an ID token from Google, hand it to our backend, and
  /// store the session it returns.
  Future<void> signInWithGoogle() async {
    if (!_checkTerms()) {
      return;
    }
    if (!GoogleAuthConfig.isConfigured) {
      _error(SignInStrings.googleNotConfigured);
      return;
    }
    if (isGoogleLoading.value) {
      return;
    }

    isGoogleLoading.value = true;
    try {
      final idToken = await _googleAuth.signIn();
      if (idToken == null) {
        // The user dismissed the Google sheet — not an error.
        return;
      }

      // AuthService stores the tokens returned by /api/auth/social.
      await _authService.socialLogin(provider: 'google', idToken: idToken);
      // Cache the signed-in user so AdminGuard can answer synchronously,
      // and so admins land in the admin panel rather than on Home.
      await AdminSession.refresh();
      await goToLanding(AdminSession.landingRoute(), afterSignIn: true);
    } on GoogleAuthException catch (error) {
      // Surface the provider's own code so setup problems are diagnosable.
      Get.log('Google sign-in failed: $error');
      _error('[${error.code}] ${error.description ?? ''}');
    } on ApiException catch (error) {
      _error(error.message);
    } on SocketException catch (error, stackTrace) {
      // The device could not open a socket at all. Log the full trace — the
      // host and port in it say which endpoint was unreachable — but show
      // the user something they can act on.
      Get.log('Google sign-in: socket failure: $error\n$stackTrace');
      _error(SignInStrings.backendUnreachable);
    } catch (error, stackTrace) {
      Get.log('Google sign-in failed: $error\n$stackTrace');
      _error('$error');
    } finally {
      isGoogleLoading.value = false;
    }
  }

  /// Apple sign-in: same hand-off as Google, plus the nonce and the name
  /// Apple shares on the first sign-in only.
  Future<void> signInWithApple() async {
    if (!_checkTerms()) {
      return;
    }
    if (!AppleAuthService.isSupported) {
      _error(SignInStrings.appleUnsupported);
      return;
    }
    if (isAppleLoading.value) {
      return;
    }

    isAppleLoading.value = true;
    try {
      final credential = await _appleAuth.signIn();
      if (credential == null) {
        // The user dismissed the Apple sheet — not an error.
        return;
      }

      await _authService.socialLogin(
        provider: 'apple',
        idToken: credential.idToken,
        name: credential.name,
        nonce: credential.rawNonce,
      );
      await AdminSession.refresh();
      await goToLanding(AdminSession.landingRoute(), afterSignIn: true);
    } on AppleAuthException catch (error) {
      Get.log('Apple sign-in failed: $error');
      _error('[${error.code}] ${error.description ?? ''}');
    } on ApiException catch (error) {
      _error(error.message);
    } on SocketException catch (error, stackTrace) {
      Get.log('Apple sign-in: socket failure: $error\n$stackTrace');
      _error(SignInStrings.backendUnreachable);
    } catch (error, stackTrace) {
      Get.log('Apple sign-in failed: $error\n$stackTrace');
      _error('$error');
    } finally {
      isAppleLoading.value = false;
    }
  }

  void _error(String message) {
    Get.snackbar(
      SignInStrings.signInFailedTitle,
      message,
      duration: SignInDurations.snackbar,
      snackPosition: SnackPosition.BOTTOM,
    );
  }
}
