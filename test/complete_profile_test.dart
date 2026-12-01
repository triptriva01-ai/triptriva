import 'package:flutter_test/flutter_test.dart';
import 'package:trip_trivia/app/modules/edit_profile/constants/edit_profile_constants.dart';
import 'package:trip_trivia/app/modules/edit_profile/controllers/edit_profile_controller.dart';

/// The required name-and-email step after a new traveller's first sign-in.
void main() {
  String? problem(String name, String email) =>
      EditProfileController.requiredFieldsProblem(name: name, email: email);

  test('name and email are both required', () {
    expect(problem('', 'a@b.com'), EditProfileStrings.nameRequired);
    expect(problem('   ', 'a@b.com'), EditProfileStrings.nameRequired);
    expect(problem('Asha', ''), EditProfileStrings.emailRequired);
  });

  test('the email must look like one', () {
    for (final bad in ['asha', 'asha@', '@b.com', 'a@b', 'a b@c.com']) {
      expect(
        problem('Asha', bad),
        EditProfileStrings.emailInvalid,
        reason: bad,
      );
    }
    expect(problem('Asha', ' asha@example.com '), isNull);
  });
}
