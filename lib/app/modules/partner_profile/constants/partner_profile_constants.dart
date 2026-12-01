/// Strings for the partner profile screen (Sheet2 Page 06).
/// Shared styling lives in `lib/app/widgets/profile/profile_theme.dart`.
abstract final class PartnerProfileStrings {
  static const title = 'Profile';
  static const backToLead = 'Back to ';
  static const brandLight = 'trip';
  static const brandBold = 'triva';
  static const accountsSection = 'Accounts & Personal';
  static const payouts = 'Payouts & bank details';
  static const language = 'Language';
  static const dataPrivacy = 'Data Control & Privacy';
  static const customerSupport = 'Customer support';
  static const about = 'About';
  static const switchToTraveller = 'Switch to traveller';
  static const logout = 'Log Out';

  static const pendingTitle = 'Coming soon';
  static String pendingMessage(String feature) =>
      '$feature will open once the screen is built.';
}

abstract final class PartnerProfileDurations {
  static const snackbar = Duration(seconds: 2);
}

abstract final class PartnerProfileSizes {
  static const headerTopSpacing = 10.0;
  static const backIconSize = 22.0;
  static const backIconToTitle = 16.0;
  static const headerToCard = 16.0;
  static const cardToBand = 16.0;
}
