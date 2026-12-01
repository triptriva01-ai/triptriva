import 'package:flutter_test/flutter_test.dart';
import 'package:trip_trivia/app/data/models/payout.dart';
import 'package:trip_trivia/app/data/models/user.dart';
import 'package:trip_trivia/app/routes/admin_guard.dart';
import 'package:trip_trivia/app/routes/app_pages.dart';

/// An approved partner verifies a bank account before the dashboard opens.
void main() {
  User partner({bool? needsAccount, String id = 'p1'}) => User.fromJson({
        'id': id,
        'name': 'Ragnar',
        'role': 'partner',
        'needsPayoutAccount': ?needsAccount,
      });

  tearDown(AdminSession.clear);

  test('a partner without a verified account lands on verification', () {
    AdminSession.remember(partner(needsAccount: true));
    expect(AdminSession.partnerLandingRoute(), Routes.PARTNER_BANK_VERIFY);
  });

  test('a verified partner lands on the dashboard', () {
    AdminSession.remember(partner(needsAccount: false));
    expect(AdminSession.partnerLandingRoute(), Routes.PARTNER_DASHBOARD);
  });

  test('responses without the flag keep the last answer for the same account',
      () {
    AdminSession.remember(partner(needsAccount: true));
    AdminSession.remember(partner());
    expect(AdminSession.needsPayoutAccount, isTrue);

    AdminSession.remember(partner(id: 'p2'));
    expect(AdminSession.needsPayoutAccount, isFalse);
  });

  test('verifying opens the dashboard from then on', () {
    AdminSession.remember(partner(needsAccount: true));
    AdminSession.payoutAccountVerified();
    expect(AdminSession.partnerLandingRoute(), Routes.PARTNER_DASHBOARD);
  });

  test('travellers are never sent to bank verification', () {
    AdminSession.remember(User.fromJson({
      'id': 'u1',
      'name': 'Guest',
      'role': 'normal',
      'needsPayoutAccount': true,
    }));
    expect(AdminSession.partnerLandingRoute(), Routes.PARTNER_START);
  });

  test('payout account reads its verification', () {
    final account = PayoutAccount.fromJson({
      'method': 'bank',
      'accountHolderName': 'Ragnar',
      'verificationStatus': 'verified',
      'registeredName': 'RAGNAR',
    });
    expect(account.isVerified, isTrue);
    expect(account.isPending, isFalse);
    expect(account.registeredName, 'RAGNAR');
    expect(
      PayoutAccount.fromJson({'verificationStatus': 'pending'}).isPending,
      isTrue,
    );
    // Verification is the server's to decide: it is never sent.
    expect(
      const PayoutAccount(method: 'bank', accountHolderName: 'R').toJson(),
      isNot(contains('verificationStatus')),
    );
  });
}
