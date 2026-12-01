/// Partner payouts — what TripTriva owes a partner and what has been paid.
///
/// TripTriva collects every guest payment, keeps its commission, releases an
/// advance to the partner straight away and the balance after the booking.
/// Admins send the money by bank transfer and record the reference.
library;

double _num(Object? value) => value is num ? value.toDouble() : 0;

DateTime? _date(Object? value) =>
    value is String ? DateTime.tryParse(value)?.toLocal() : null;

String _text(Object? value) => value is String ? value : '';

/// Where a partner's money goes: a bank account or a UPI id.
class PayoutAccount {
  const PayoutAccount({
    required this.method,
    required this.accountHolderName,
    this.accountNumber = '',
    this.ifsc = '',
    this.bankName = '',
    this.upiId = '',
    this.verificationStatus = '',
    this.registeredName = '',
    this.verificationReference = '',
  });

  factory PayoutAccount.fromJson(Map<String, dynamic> json) => PayoutAccount(
    method: _text(json['method']),
    accountHolderName: _text(json['accountHolderName']),
    accountNumber: _text(json['accountNumber']),
    ifsc: _text(json['ifsc']),
    bankName: _text(json['bankName']),
    upiId: _text(json['upiId']),
    verificationStatus: _text(json['verificationStatus']),
    registeredName: _text(json['registeredName']),
    verificationReference: _text(json['verificationReference']),
  );

  static const bank = 'bank';
  static const upi = 'upi';

  final String method;
  final String accountHolderName;

  /// Masked to the last 4 digits on partner screens; in full for admins.
  final String accountNumber;
  final String ifsc;
  final String bankName;
  final String upiId;

  /// `verified`, `pending` (the bank hasn't answered yet) or `unverified`.
  final String verificationStatus;

  /// The holder's name as the bank has it; empty if it didn't say.
  final String registeredName;

  /// Admin screens only: which check this is, sent back when reviewing it.
  final String verificationReference;

  bool get isUpi => method == upi;
  bool get isVerified => verificationStatus == 'verified';
  bool get isPending => verificationStatus == 'pending';

  /// One line: "SBIN0001234 · ••••9012" or the UPI id.
  String get summary => isUpi
      ? upiId
      : [ifsc, accountNumber].where((part) => part.isNotEmpty).join(' · ');

  Map<String, dynamic> toJson() => {
    'method': method,
    'accountHolderName': accountHolderName,
    if (!isUpi) 'accountNumber': accountNumber,
    if (!isUpi) 'ifsc': ifsc,
    if (!isUpi && bankName.isNotEmpty) 'bankName': bankName,
    if (isUpi) 'upiId': upiId,
  };
}

/// One amount owed for one booking: an advance, the balance, or a
/// cancellation adjustment (negative when the partner owes it back).
class PayoutEntry {
  const PayoutEntry({
    required this.id,
    required this.bookingId,
    required this.kind,
    required this.amount,
    required this.currency,
    required this.status,
    required this.listingTitle,
    required this.guestPaid,
    required this.commissionPercent,
    this.dueAt,
    this.bookingDate,
    this.paidAt,
    this.note = '',
    this.reference = '',
  });

  factory PayoutEntry.fromJson(Map<String, dynamic> json) => PayoutEntry(
    id: _text(json['id']),
    bookingId: _text(json['bookingId']),
    kind: _text(json['kind']),
    amount: _num(json['amount']),
    currency: _text(json['currency']).isEmpty ? 'INR' : _text(json['currency']),
    status: _text(json['status']),
    listingTitle: _text(json['listingTitle']),
    guestPaid: _num(json['guestPaid']),
    commissionPercent: _num(json['commissionPercent']),
    dueAt: _date(json['dueAt']),
    // A calendar day: keep it as stored rather than shifting time zones.
    bookingDate: json['bookingDate'] is String
        ? DateTime.tryParse(json['bookingDate'] as String)
        : null,
    paidAt: _date(json['paidAt']),
    note: _text(json['note']),
    reference: _text(json['reference']),
  );

  final String id;
  final String bookingId;

  /// advance / balance / adjustment.
  final String kind;
  final double amount;
  final String currency;

  /// pending / paid / cancelled.
  final String status;
  final String listingTitle;
  final double guestPaid;
  final double commissionPercent;
  final DateTime? dueAt;
  final DateTime? bookingDate;
  final DateTime? paidAt;
  final String note;
  final String reference;

  bool get isPaid => status == 'paid';
  bool get isCancelled => status == 'cancelled';
  bool get isRecovery => amount < 0;

  String get kindLabel => switch (kind) {
    'advance' => 'Advance',
    'balance' => 'Balance',
    'adjustment' => isRecovery ? 'Recovered' : 'Adjustment',
    _ => kind,
  };

  String get statusLabel => switch (status) {
    'paid' => 'Paid',
    'cancelled' => 'Cancelled',
    _ when dueAt != null && dueAt!.isAfter(DateTime.now()) => 'Upcoming',
    _ => 'Due',
  };
}

/// The earnings page: totals, the split rules, the account and the entries.
class PayoutSummary {
  const PayoutSummary({
    required this.dueNow,
    required this.upcoming,
    required this.paidTotal,
    required this.commissionPercent,
    required this.advancePercent,
    required this.entries,
    this.account,
  });

  factory PayoutSummary.fromJson(Map<String, dynamic> json) {
    final entries = json['entries'];
    final items = entries is Map ? entries['items'] : null;
    final account = json['account'];
    return PayoutSummary(
      dueNow: _num(json['dueNow']),
      upcoming: _num(json['upcoming']),
      paidTotal: _num(json['paidTotal']),
      commissionPercent: _num(json['commissionPercent']),
      advancePercent: _num(json['advancePercent']),
      account: account is Map
          ? PayoutAccount.fromJson(account.cast<String, dynamic>())
          : null,
      entries: items is List
          ? items
                .whereType<Map>()
                .map((e) => PayoutEntry.fromJson(e.cast<String, dynamic>()))
                .toList()
          : const [],
    );
  }

  /// Negative when a recovered advance is waiting on future earnings.
  final double dueNow;
  final double upcoming;
  final double paidTotal;
  final double commissionPercent;
  final double advancePercent;
  final PayoutAccount? account;
  final List<PayoutEntry> entries;
}

/// A partner's payout account waiting for the TripTriva team to check it.
class AdminPayoutAccountReview {
  const AdminPayoutAccountReview({
    required this.partnerId,
    required this.contactName,
    required this.businessName,
    required this.phone,
    required this.email,
    required this.account,
  });

  factory AdminPayoutAccountReview.fromJson(Map<String, dynamic> json) =>
      AdminPayoutAccountReview(
        partnerId: _text(json['partnerId']),
        contactName: _text(json['contactName']),
        businessName: _text(json['businessName']),
        phone: _text(json['phone']),
        email: _text(json['email']),
        account: PayoutAccount.fromJson(
          (json['account'] as Map? ?? const {}).cast<String, dynamic>(),
        ),
      );

  final String partnerId;

  /// The name on the approved application: the account should be in this
  /// name or the business's.
  final String contactName;
  final String businessName;
  final String phone;
  final String email;

  /// In full, to send the test deposit.
  final PayoutAccount account;

  String get title => businessName.isNotEmpty ? businessName : contactName;
}

/// A row of the admin payouts list.
class AdminPartnerPayout {
  const AdminPartnerPayout({
    required this.partnerId,
    required this.partnerName,
    required this.businessName,
    required this.phone,
    required this.email,
    required this.dueNow,
    required this.upcoming,
    required this.dueEntries,
    this.oldestDueAt,
    this.account,
  });

  factory AdminPartnerPayout.fromJson(Map<String, dynamic> json) {
    final account = json['account'];
    return AdminPartnerPayout(
      partnerId: _text(json['partnerId']),
      partnerName: _text(json['partnerName']),
      businessName: _text(json['businessName']),
      phone: _text(json['phone']),
      email: _text(json['email']),
      dueNow: _num(json['dueNow']),
      upcoming: _num(json['upcoming']),
      dueEntries: (json['dueEntries'] as num?)?.toInt() ?? 0,
      oldestDueAt: _date(json['oldestDueAt']),
      account: account is Map
          ? PayoutAccount.fromJson(account.cast<String, dynamic>())
          : null,
    );
  }

  final String partnerId;
  final String partnerName;
  final String businessName;
  final String phone;
  final String email;
  final double dueNow;
  final double upcoming;
  final int dueEntries;
  final DateTime? oldestDueAt;
  final PayoutAccount? account;

  bool get canSettle => dueNow > 0;

  String get title => businessName.isNotEmpty ? businessName : partnerName;
}

/// "₹1,234.50" — Indian grouping, paise only when there are some.
String formatRupees(double amount) {
  final negative = amount < 0;
  final value = amount.abs();
  final rupees = value.truncate();
  final paise = ((value - rupees) * 100).round();

  final digits = rupees.toString();
  String grouped;
  if (digits.length <= 3) {
    grouped = digits;
  } else {
    final head = digits.substring(0, digits.length - 3);
    final tail = digits.substring(digits.length - 3);
    final pairs = <String>[];
    for (var i = head.length; i > 0; i -= 2) {
      pairs.insert(0, head.substring(i - 2 < 0 ? 0 : i - 2, i));
    }
    grouped = '${pairs.join(',')},$tail';
  }

  final cents = paise == 0 ? '' : '.${paise.toString().padLeft(2, '0')}';
  return '${negative ? '−' : ''}₹$grouped$cents';
}
