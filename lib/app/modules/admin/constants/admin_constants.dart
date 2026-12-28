import 'package:flutter/material.dart';

abstract final class AdminStrings {
  static const revenue = 'Revenue';
  static const activities = 'Activities';
  static const payment = 'Payment';
  static const users = 'Users';
  static const admin = 'Admin';

  static const paymentRelease = 'Payment Release';
  static const editProfile = 'Edit Profile';
  static const financialHub = 'Financial Hub';

  static const thisMonthTotal = 'THIS MONTH SO FAR';
  static const yearTotal = 'THIS YEAR';
  static const incomeGrowth = 'Income Over Time';
  static const incomeCategories = 'Income Categories';
  static const usersCategories = 'User Categories';
  static const bookings = 'Bookings';
  static const total = 'Total';

  static const acceptedActivity = 'Accepted activity';
  static const pendingActivity = 'Pending activity';
  static const reject = 'Reject';
  static const accept = 'Accept';
  static const viewDetails = 'View details';

  static const sortByUser = 'Sort by user';
  static const sortByDate = 'Sort by date';
  static const advancePending = 'Advance pending:';
  static const advancePaid = 'Advance paid:';
  static const paymentCompleted = 'Payment completed:';
  static const fullAmountPaid = 'Full amount paid:';
  static const pending = 'pending:';
  static const secondPayment = '2nd payment:';
  static const fullAmount = 'Full Amount';
  static const viewLess = 'View less';
  static const bookingIdPrefix = 'Booking ID: ';

  static const filterAll = 'All';
  static const filterHouseBoat = 'Houseboat';
  static const filterStay = 'Stay';
  static const filterAdventure = 'Adventure';
  static const filterPartner = 'Partner';
  static const filterNormal = 'Normal';
  static const filterPending = 'Pending';
  static const filterApproved = 'Approved';
  static const filterRejected = 'Rejected';

  static const partnerApplications = 'Partner applications';
  static const partnerApplicationsHint = 'Review requests to become a partner';
  // Send notification
  static const broadcast = 'Send notification';
  static const broadcastHint = 'Offers and announcements to app users';
  static const broadcastWho = 'Send to';
  static const broadcastAll = 'Everyone';
  static const broadcastTravellers = 'Travellers';
  static const broadcastPartners = 'Partners';
  static const broadcastKind = 'Type';
  static const broadcastOffer = 'Offer';
  static const broadcastAnnouncement = 'Announcement';
  static const broadcastTitle = 'Title';
  static const broadcastMessage = 'Message';
  static const broadcastLink = 'Link (optional)';
  static const broadcastLinkHint = 'https://… opened when tapped';
  static const broadcastSend = 'Send';
  static const broadcastConfirmTitle = 'Send this notification?';
  static String broadcastConfirm(String who) =>
      'It goes to $who, in the app and on their phones. It can\'t be taken back.';
  static String broadcastSent(int count) =>
      'Sent to $count ${count == 1 ? 'person' : 'people'}';
  static const broadcastOnePerson = 'One person';
  static const broadcastFindPerson = 'Search name, email or phone';
  static const broadcastNoMatch = 'No traveller or partner matches that.';
  static const broadcastPickPerson = 'Choose who to send it to.';
  static const broadcastChange = 'Change';
  static const broadcastToPerson = 'Send to this person';
  static const notifyUser = 'Send notification or offer';
  static const roleTraveller = 'Traveller';
  static const rolePartner = 'Partner';
  static const broadcastNeedsText = 'Enter a title and a message.';
  static const broadcastBadLink = 'The link must start with https://';

  // Refunds
  static const refunds = 'Refunds to process';
  static const refundsHint = 'Refunds that could not be paid automatically';
  static const refundsOwedTo = 'Owed to';
  static const refundsEmpty =
      'No refunds waiting. Everything has been paid back.';
  static const refundViaRazorpay = 'Refund via Razorpay';
  static const refundRecordBank = 'Paid by bank';
  static const refundRecordTitle = 'Record a bank refund';
  static String refundRecordBody(String amount, String guest) =>
      'Only after you have sent $amount to $guest. Enter the bank reference (UTR).';
  static const refundReference = 'Bank reference (UTR)';
  static const refundRecord = 'Record refund';
  static const refundDone = 'Refund recorded and the guest notified';
  static const refundConfirmTitle = 'Refund through Razorpay?';
  static String refundConfirmBody(String amount) =>
      '$amount goes back to the card or UPI the guest paid with.';

  // Partner statement
  static const payoutHistory = 'Payout history';
  static const statementPaid = 'Paid so far';
  static const statementEmpty = 'No payouts yet.';

  static const deleteUser = 'Delete account';
  static const deleteUserTitle = 'Delete this account?';
  static String deleteUserMessage(String name) =>
      "$name's account and personal data will be removed for good. Their "
      'past bookings stay for the accounts, without their details. This '
      "can't be undone.";
  static String userDeleted(String name) => "$name's account was deleted";
  static const cantDeleteTitle = "Can't delete yet";
  static const supportQueries = 'Support queries';
  static const supportQueriesHint = 'Problems sent from Customer Support';
  static const supportOpen = 'Open';
  static const supportResolved = 'Resolved';
  static const supportEmpty = 'No queries here';
  static const supportEmail = 'Email';
  static const supportCall = 'Call';
  static const supportMarkResolved = 'Mark resolved';
  static const supportReopen = 'Reopen';
  static const supportNoContact = 'This person left no email or phone number.';
  static const supportMailSubject = 'Your TripTriva support request';
  static const supportNoMailApp = 'No email app is set up on this phone.';
  static const supportNoPhoneApp = 'Calls are not available on this phone.';

  // ── Partner payouts ──
  static const partnerPayouts = 'Partner payouts';
  static const partnerPayoutsHint = 'Send partners what they are owed';
  static const payoutsHint =
      'Send the "due now" amount from the bank to the partner, then record '
      'the transfer reference here. Partners are told when it is recorded.';
  static const noPayoutsDue = 'No partner is owed anything right now.';
  static const autoPayoutsOnHint =
      'Automatic payouts are on: what falls due (the advance at booking, the '
      'balance 24 hours before the trip) is sent through Cashfree every few '
      'minutes to partners with a verified account and their GST status. '
      'You can still record a bank transfer by hand.';
  static const autoPayouts = 'Automatic transfers';
  static const autoPayoutsOn = 'On';
  static const autoPayoutsOff = 'Off';
  static const autoPayoutsOffHint =
      'Off — add the Cashfree Payouts keys on the server and switch '
      'AutoPayouts:Enabled on to send payouts automatically.';
  static const noTransfersYet = 'No automatic transfers yet.';
  static const dueNow = 'Due now';
  static const upcoming = 'Upcoming';
  static const toRecover = 'To recover from next payout';
  static const noPayoutAccount =
      'This partner has not added bank or UPI details yet.';
  static const accountsToVerify = 'Bank accounts to verify';
  static const accountsToVerifyHint =
      'Send ₹1 to each account by IMPS from the TripTriva bank. Your bank app '
      'shows the beneficiary name: it must match the partner or their '
      'business. Then mark it verified, or reject it with a reason.';
  static const verify = 'Verify';
  static const verifyAccountTitle = 'Mark account verified';
  static String verifyAccountBody(String contact, String business) =>
      'Only if the ₹1 test went through and the name your bank showed matches '
      '$contact or $business.';
  static const nameShownByBank = 'Name shown by your bank';
  static const markVerified = 'Mark verified';
  static const rejectAccountTitle = 'Reject this account';
  static const rejectAccountBody =
      'The partner sees this reason and adds their account again.';
  static const rejectReason = 'Reason';
  static const rejectReasonRequired = 'Say why, so the partner can fix it.';
  static String accountVerified(String name) => "$name's account is verified";
  static String accountRejected(String name) =>
      "$name's account was rejected; they've been told why";
  static const nameOnApplication = 'Name on application';
  static const waitingForAccount = 'Waiting for a verified bank account';
  static const accountHolder = 'Account holder';
  static const accountNumber = 'Account number';
  static const ifsc = 'IFSC';
  static const bankName = 'Bank';
  static const upiId = 'UPI ID';
  static const copy = 'Copy';
  static const copiedTitle = 'Copied';
  static const markPaid = 'Mark paid';
  static const recordTransferTitle = 'Record transfer';
  static const transferReference = 'Bank reference (UTR)';
  static const transferReferenceRequired =
      'Enter the reference from your bank.';
  static String recordTransfer(String amount) => 'Record transfer of $amount';
  static String recordTransferBody(String amount, String partner) =>
      'Only record this after sending $amount to $partner. Enter the '
      "reference from your bank's confirmation.";
  static String payoutRecorded(String amount, String partner) =>
      '$amount to $partner recorded as paid.';
  static const approve = 'Approve';
  static const cancel = 'Cancel';
  static const doneTitle = 'Done';
  static const rejectApplicationTitle = 'Reject application?';
  static const rejectReasonHint = 'Reason (optional) — the applicant sees this';
  static const documentOpenFailed = 'Could not open the document.';
  static const contact = 'Contact';
  static const address = 'Address';
  static const documents = 'Documents';
  static const listingTypes = 'Wants to list';
  static const rejectionReason = 'Rejection reason';
  static const submittedOn = 'Submitted';
  static String applicationApproved(String name) =>
      '$name is now a partner. They can add listings after reopening the app.';
  static String applicationRejected(String name) =>
      '$name was rejected and can apply again.';
  static String documentLabel(int index) => 'Document ${index + 1}';

  static const userActive = 'Active';
  static const userInactive = 'Deactivated';
  static const deactivate = 'Deactivate';
  static const activate = 'Activate';
  static const deactivateTitle = 'Deactivate this account?';
  static const deactivateMessage =
      'They will be signed out on every device '
      'within 15 minutes and can no longer sign in.';

  static const accountsSection = 'Accounts & Personal';
  static const language = 'Language';
  static const logOut = 'Log Out';
  static const update = 'Update';
  static const changePicture = 'Change Picture';

  static const fieldUsername = 'Username';
  static const fieldEmail = 'Email ID';
  static const fieldPhone = 'Phone Number';
  static const fieldPassword = 'Password';

  static const empty = 'Nothing to show yet.';
  static const accessDenied = 'This area is for administrators only.';
  static const identityLocked =
      'Only the name can be changed here. The '
      'admin email and phone number are fixed.';

  static String bookingsCount(int count) =>
      count == 1 ? '1 Booking' : '$count Bookings';

  static const errorTitle = 'Something went wrong';
}

abstract final class AdminDurations {
  static const snackbar = Duration(seconds: 2);
}

abstract final class AdminSizes {
  static const pagePadding = 20.0;

  static const headerTop = 60.0;
  static const headerBottom = 20.0;
  static const headerWashHeight = 280.0;
  static const headerRadius = 40.0;

  static const cardRadius = 24.0;
  static const cardPadding = 20.0;
  static const sectionGap = 24.0;
  static const listGap = 16.0;

  /// Minimums, not fixed sizes: everything grows with the system font.
  static const statCardMinHeight = 140.0;
  static const chipHeight = 33.0;
  static const chipRadius = 20.0;
  static const chipGap = 10.0;

  static const avatarSize = 48.0;
  static const smallAvatarSize = 30.0;
  static const tinyAvatarSize = 12.0;

  static const chartHeight = 218.0;
  static const donutSize = 128.0;
  static const donutGap = 32.0;

  static const navHeight = 72.0;
  static const navRadius = 40.0;
  static const navPillWidth = 46.0;
  static const navPillHeight = 34.0;

  static const progressDotSize = 14.0;
  static const progressTrackHeight = 2.0;

  static const sheetRadius = 30.0;
  static const fieldRadius = 68.0;
  static const fieldMinHeight = 50.0;

  static const listBottomPadding = 40.0;
}

abstract final class AdminPalette {
  static const green = Color(0xFF1F7A63);
  static const blue = Color(0xFF2D9CDB);
  static const deepBlue = Color(0xFF004A6D);
  static const tealDark = Color(0xFF004D3C);
  static const blueDark = Color(0xFF005A84);

  static const white = Colors.white;
  static const black = Colors.black;

  static const page = Color(0xFFF9F9FC);
  static const washTop = Color(0xFFE0F2F1);

  static const heading = Color(0xFF1A1C1E);
  static const body = Color(0xFF3E4944);
  static const muted = Color(0xFF6F7A74);
  static const meta = Color(0xFF42474F);
  static const chipInactive = Color(0xFF42474F);
  static const border = Color(0x4DBEC9C3);
  static const softBorder = Color(0x33BEC9C3);
  static const hairline = Color(0xFFD9D9D9);
  static const navInactive = Color(0xFF7B7B7B);
  static const fieldBorder = Color(0xFFBABABA);

  /// Payment stages.
  static const stagePending = Color(0xFFFF0000);
  static const stageAdvance = Color(0xFFFFC800);
  static const stageComplete = Color(0xFF00B919);
  static const stageIdle = Color(0xFFD5D5D5);

  static const trend = Color(0xFF1F7A62);
  static const trendDown = Color(0xFFD64545);
}

abstract final class AdminGradients {
  /// The "prime g" brand gradient.
  static const prime = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [AdminPalette.green, AdminPalette.blue],
  );

  /// Mint wash behind the revenue header.
  static const headerWash = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [AdminPalette.washTop, AdminPalette.page],
  );

  /// Card background on the payment sheets: brand tint washed out by white.
  static const cardWash = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    stops: [0, 0.0001, 0.1827],
    colors: [Color(0x99FFFFFF), Color(0xD1FFFFFF), AdminPalette.white],
  );

  /// Hairline that fades out towards both ends.
  static const rule = LinearGradient(
    colors: [Color(0x00000000), Color(0xFFB5B5B5), Color(0x00000000)],
  );

  /// Profile card: brand gradient almost entirely veiled by white.
  static const profileCard = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    stops: [0, 0.2163],
    colors: [Color(0xB3FFFFFF), AdminPalette.white],
  );
}

abstract final class AdminStyle {
  /// Colour is replaced by the brand gradient shader.
  static const pageTitle = TextStyle(
    color: AdminPalette.white,
    fontSize: 20,
    fontWeight: FontWeight.w700,
    height: 1.4,
  );

  static const sectionTitle = TextStyle(
    color: AdminPalette.heading,
    fontSize: 18,
    fontWeight: FontWeight.w700,
    height: 1.56,
  );

  static const statLabel = TextStyle(
    color: AdminPalette.muted,
    fontSize: 10,
    fontWeight: FontWeight.w700,
    height: 1.5,
    letterSpacing: 0.5,
  );

  static const statValue = TextStyle(
    color: AdminPalette.heading,
    fontSize: 20,
    fontWeight: FontWeight.w700,
    height: 1.4,
  );

  static const statCaption = TextStyle(
    color: AdminPalette.muted,
    fontSize: 12,
    fontWeight: FontWeight.w500,
    height: 1.33,
  );

  static const statTrend = TextStyle(
    color: AdminPalette.trend,
    fontSize: 12,
    fontWeight: FontWeight.w700,
    height: 1.33,
  );

  static const chip = TextStyle(
    color: AdminPalette.chipInactive,
    fontSize: 18,
    fontWeight: FontWeight.w500,
    height: 1.17,
  );

  /// Colour is replaced by the brand gradient shader.
  static const chipActive = TextStyle(
    color: AdminPalette.white,
    fontSize: 18,
    fontWeight: FontWeight.w500,
    height: 1.17,
  );

  static const tab = TextStyle(
    color: Color(0xFF2D2C2C),
    fontSize: 18,
    fontWeight: FontWeight.w400,
    height: 1.56,
  );

  static const tabActive = TextStyle(
    color: AdminPalette.white,
    fontSize: 20,
    fontWeight: FontWeight.w700,
    height: 1.4,
  );

  static const cardTitle = TextStyle(
    color: AdminPalette.heading,
    fontSize: 16,
    fontWeight: FontWeight.w700,
    height: 1.5,
  );

  static const cardCategory = TextStyle(
    color: AdminPalette.green,
    fontSize: 12,
    fontWeight: FontWeight.w400,
    height: 1.33,
    letterSpacing: 0.6,
  );

  static const cardOwner = TextStyle(
    color: AdminPalette.black,
    fontSize: 12,
    fontWeight: FontWeight.w600,
    height: 1.33,
    letterSpacing: 0.6,
  );

  static const cardMeta = TextStyle(
    color: AdminPalette.muted,
    fontSize: 11,
    fontWeight: FontWeight.w500,
    height: 1.45,
  );

  static const cardAmount = TextStyle(
    color: AdminPalette.green,
    fontSize: 18,
    fontWeight: FontWeight.w700,
    height: 1.56,
  );

  static const personName = TextStyle(
    color: AdminPalette.meta,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.43,
  );

  static const stageAmount = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w800,
    height: 1.56,
  );

  static const stageLabel = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w400,
    height: 1,
    letterSpacing: 0.6,
  );

  static const stageChip = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w700,
    height: 1.45,
    letterSpacing: 0.6,
  );

  static const slotMeta = TextStyle(
    color: AdminPalette.meta,
    fontSize: 13,
    fontWeight: FontWeight.w600,
    height: 1.23,
    letterSpacing: 0.6,
  );

  static const billLabel = TextStyle(
    color: Color(0xFF727783),
    fontSize: 16,
    fontWeight: FontWeight.w400,
    height: 1.06,
    letterSpacing: -0.16,
  );

  static const billTotal = TextStyle(
    color: Color(0xFF2D2C2C),
    fontSize: 16,
    fontWeight: FontWeight.w700,
    height: 1.06,
    letterSpacing: -0.16,
  );

  static const rejectAction = TextStyle(
    color: AdminPalette.stagePending,
    fontSize: 16,
    fontWeight: FontWeight.w400,
    height: 1.19,
  );

  static const linkAction = TextStyle(
    color: AdminPalette.blue,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    height: 1.19,
    decoration: TextDecoration.underline,
    decorationColor: AdminPalette.blue,
  );

  static const navLabel = TextStyle(
    color: AdminPalette.navInactive,
    fontSize: 12,
    fontWeight: FontWeight.w400,
    height: 1.17,
  );

  /// Colour is replaced by the brand gradient shader.
  static const navLabelActive = TextStyle(
    color: AdminPalette.white,
    fontSize: 12,
    fontWeight: FontWeight.w500,
    height: 1.17,
  );

  static const profileName = TextStyle(
    color: AdminPalette.black,
    fontSize: 26,
    fontWeight: FontWeight.w700,
    height: 1.15,
  );

  static const profilePhone = TextStyle(
    color: AdminPalette.black,
    fontSize: 16,
    fontWeight: FontWeight.w400,
    height: 1.19,
  );

  static const settingsSection = TextStyle(
    color: Color(0xFF727783),
    fontSize: 16,
    fontWeight: FontWeight.w600,
    height: 1.19,
  );

  static const settingsRow = TextStyle(
    color: AdminPalette.black,
    fontSize: 20,
    fontWeight: FontWeight.w400,
    height: 1.15,
  );

  static const fieldLabel = TextStyle(
    color: AdminPalette.black,
    fontSize: 18,
    fontWeight: FontWeight.w500,
    height: 1.17,
  );

  static const fieldValue = TextStyle(
    color: AdminPalette.black,
    fontSize: 12,
    fontWeight: FontWeight.w400,
    height: 1.17,
  );

  static const cta = TextStyle(
    color: AdminPalette.white,
    fontSize: 18,
    fontWeight: FontWeight.w700,
    height: 1.17,
  );
}
