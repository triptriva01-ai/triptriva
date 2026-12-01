import 'package:flutter_test/flutter_test.dart';
import 'package:trip_trivia/app/modules/partner_onboarding/controllers/partner_onboarding_controller.dart';

/// The partner application is checked in the app the way the server checks
/// it, so it is never refused only at the very end.
void main() {
  test('emails need a real address', () {
    expect(PartnerOnboardingController.isValidEmail('name@example.com'), isTrue);
    expect(PartnerOnboardingController.isValidEmail(' name@example.co.in '), isTrue);
    for (final bad in ['sss', 'a@b', 'a b@x.com', '@x.com', '']) {
      expect(PartnerOnboardingController.isValidEmail(bad), isFalse, reason: bad);
    }
  });

  test("the server's field errors are shown in plain words", () {
    expect(
      PartnerOnboardingController.friendlySubmitError(
        'contactPhone must be a valid number (10-15 digits, optional leading +).',
      ),
      'Check your mobile number: 10 digits.',
    );
    expect(
      PartnerOnboardingController.friendlySubmitError(
        'pincode must be a 6-digit Indian PIN code.',
      ),
      'Enter a 6-digit PIN code in your address.',
    );
    // Anything else is passed through unchanged.
    expect(
      PartnerOnboardingController.friendlySubmitError('No internet connection.'),
      'No internet connection.',
    );
  });
}
