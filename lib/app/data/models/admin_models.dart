/// Models behind the admin panel: revenue, activity approvals and payment
/// release.
library;

double? _toDouble(dynamic value) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value);
  return null;
}

int? _toInt(dynamic value) {
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value);
  return null;
}

const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// A request to become a partner, from `/api/admin/partner-applications`.
class PartnerApplication {
  const PartnerApplication({
    required this.id,
    required this.status,
    required this.businessName,
    this.listingTypes = const [],
    this.contactName = '',
    this.contactPhone = '',
    this.contactEmail = '',
    this.address = '',
    this.gstin = '',
    this.gstStatus = '',
    this.pan = '',
    this.panVerified = false,
    this.panName = '',
    this.aadhaarMasked = '',
    this.aadhaarName = '',
    this.identityDocumentType = '',
    this.documentUrls = const [],
    this.description = '',
    this.submittedAt = '',
    this.rejectionReason = '',
  });

  factory PartnerApplication.fromJson(Map<String, dynamic> json) {
    String text(String key) => '${json[key] ?? ''}'.trim();
    List<String> strings(String key) => json[key] is List
        ? (json[key] as List).map((e) => '$e').toList()
        : const [];

    return PartnerApplication(
      id: text('applicationId'),
      status: text('status'),
      businessName: text('businessName'),
      listingTypes: strings('listingTypes').map(_categoryLabel).toList(),
      contactName: text('contactName'),
      contactPhone: text('contactPhone'),
      contactEmail: text('contactEmail'),
      address: [
        text('addressLine'),
        text('city'),
        text('state'),
        text('pincode'),
      ].where((part) => part.isNotEmpty).join(', '),
      gstin: text('gstin'),
      gstStatus: switch (json['gstRegistered']) {
        true => [
          'Registered · ${text('gstin')}',
          if (text('gstState').isNotEmpty) '(${text('gstState')})',
        ].join(' '),
        false => 'Not registered (no TCS)',
        _ => text('gstin'),
      },
      pan: text('pan'),
      panVerified: json['panVerified'] == true,
      panName: text('panName'),
      aadhaarMasked: text('aadhaarMasked'),
      aadhaarName: text('aadhaarName'),
      identityDocumentType: text('identityDocumentType'),
      documentUrls: strings('documentUrls'),
      description: text('description'),
      submittedAt: _shortDate(json['submittedAt']),
      rejectionReason: text('rejectionReason'),
    );
  }

  final String id;

  /// `pending`, `approved` or `rejected`.
  final String status;
  final String businessName;
  final List<String> listingTypes;
  final String contactName;
  final String contactPhone;
  final String contactEmail;
  final String address;
  final String gstin;

  /// "Registered · 32ABCDE1234F1Z5 (Kerala)", "Not registered (no TCS)",
  /// or just the GSTIN on older applications.
  final String gstStatus;
  final String pan;

  /// Checked with the Income Tax Department (Cashfree Secure ID).
  final bool panVerified;

  /// The name on the department's records, when verified.
  final String panName;

  /// "XXXX XXXX 1234" when Aadhaar was shared through DigiLocker; empty when
  /// another ID was uploaded instead.
  final String aadhaarMasked;
  final String aadhaarName;
  final String identityDocumentType;

  /// Private references ("doc:documents/…"); open with
  /// `AdminService.getPartnerDocument`, never as a public URL.
  final List<String> documentUrls;
  final String description;
  final String submittedAt;
  final String rejectionReason;

  bool get isPending => status == 'pending';
}

/// ISO date → "Sep 12, 2026"; anything else as it came.
String _shortDate(dynamic value) {
  final date = DateTime.tryParse('${value ?? ''}');
  if (date == null) return '${value ?? ''}';
  return '${_months[date.month - 1]} ${date.day}, ${date.year}';
}

/// `houseboat` → "House Boat".
String _categoryLabel(String value) => switch (value.toLowerCase()) {
  'houseboat' => 'House Boat',
  'stay' => 'Stay',
  'adventure' => 'Adventure',
  _ => value,
};

/// The two stat cards at the top of the Revenue dashboard.
class RevenueSummary {
  const RevenueSummary({
    this.monthTotal = 0,
    this.yearTotal = 0,
    this.monthGrowthPercent,
    this.previousPeriodTotal = 0,
    this.lastMonthTotal = 0,
    this.bookingCount = 0,
    this.asOf,
  });

  factory RevenueSummary.fromJson(Map<String, dynamic> json) {
    return RevenueSummary(
      monthTotal: _toDouble(json['monthTotal'] ?? json['thisMonthTotal']) ?? 0,
      yearTotal: _toDouble(json['yearTotal']) ?? 0,
      // Null when last month had nothing to compare with — not "0%".
      monthGrowthPercent: _toDouble(
        json['monthGrowthPercent'] ?? json['growthPercent'],
      ),
      previousPeriodTotal: _toDouble(json['previousPeriodTotal']) ?? 0,
      lastMonthTotal: _toDouble(json['lastMonthTotal']) ?? 0,
      bookingCount:
          _toInt(json['bookingCount'] ?? json['totalBookingsThisYear']) ?? 0,
      asOf: DateTime.tryParse('${json['asOf'] ?? ''}'),
    );
  }

  /// This calendar month so far.
  final double monthTotal;
  final double yearTotal;

  /// This month so far against the same days of last month, e.g. 12.5 for
  /// "+12.5%". Null when those days of last month had no income.
  final double? monthGrowthPercent;

  /// Last month, up to the same day and time — what the growth compares to.
  final double previousPeriodTotal;

  /// The whole of last month.
  final double lastMonthTotal;

  final int bookingCount;

  /// When the figures were worked out (UTC).
  final DateTime? asOf;
}

/// One day of the income curve.
class RevenuePoint {
  const RevenuePoint({required this.label, required this.value, this.date});

  factory RevenuePoint.fromJson(Map<String, dynamic> json) {
    final date = DateTime.tryParse('${json['date'] ?? ''}');
    return RevenuePoint(
      label: '${json['label'] ?? (date == null ? '' : '${date.day}')}',
      value: _toDouble(json['value'] ?? json['amount']) ?? 0,
      date: date,
    );
  }

  /// X-axis caption, e.g. "3".
  final String label;
  final double value;

  /// The calendar day (India time), when the server gave one.
  final DateTime? date;
}

/// A booking row on the Revenue dashboard.
class AdminBooking {
  const AdminBooking({
    required this.id,
    required this.title,
    this.listingName = '',
    this.category = '',
    this.imageUrl = '',
    this.amount = 0,
    this.dateRange = '',
  });

  factory AdminBooking.fromJson(Map<String, dynamic> json) {
    return AdminBooking(
      id: '${json['id'] ?? json['bookingId'] ?? ''}',
      title:
          '${json['title'] ?? json['customerName'] ?? json['guestName'] ?? ''}',
      listingName: '${json['listingName'] ?? json['listingTitle'] ?? ''}',
      category: _categoryLabel('${json['category'] ?? ''}'),
      imageUrl: '${json['imageUrl'] ?? ''}',
      amount: _toDouble(json['amount'] ?? json['netAmount']) ?? 0,
      dateRange: '${json['dateRange'] ?? _shortDate(json['bookingDate'])}',
    );
  }

  final String id;
  final String title;
  final String listingName;
  final String category;
  final String imageUrl;
  final double amount;

  /// "Sep 12 - Sep 14, 2023".
  final String dateRange;
}

/// Whether a submitted activity has been reviewed yet.
enum ActivityStatus { pending, accepted, rejected }

/// An activity awaiting — or past — admin approval.
class AdminActivitySubmission {
  const AdminActivitySubmission({
    required this.id,
    required this.name,
    this.category = '',
    this.imageUrl = '',
    this.ownerName = '',
    this.ownerAvatarUrl = '',
    this.dateRange = '',
    this.status = ActivityStatus.pending,
  });

  factory AdminActivitySubmission.fromJson(Map<String, dynamic> json) {
    return AdminActivitySubmission(
      id: '${json['id'] ?? ''}',
      name: '${json['name'] ?? json['title'] ?? ''}',
      category: _categoryLabel('${json['category'] ?? ''}'),
      imageUrl: '${json['imageUrl'] ?? json['coverImage'] ?? ''}',
      ownerName:
          '${json['ownerName'] ?? json['partnerName'] ?? json['hostName'] ?? ''}',
      ownerAvatarUrl: '${json['ownerAvatarUrl'] ?? ''}',
      dateRange: '${json['dateRange'] ?? _shortDate(json['createdAt'])}',
      status: _statusFrom('${json['status'] ?? ''}'),
    );
  }

  final String id;
  final String name;
  final String category;
  final String imageUrl;
  final String ownerName;
  final String ownerAvatarUrl;
  final String dateRange;
  final ActivityStatus status;

  bool get isPending => status == ActivityStatus.pending;

  static ActivityStatus _statusFrom(String value) {
    return switch (value.toLowerCase()) {
      'accepted' || 'approved' => ActivityStatus.accepted,
      'rejected' => ActivityStatus.rejected,
      _ => ActivityStatus.pending,
    };
  }
}

/// How far along a booking's payment is.
///
/// The design shows a three-stop track: nothing paid, advance paid, and paid
/// in full.
enum PaymentStage { pending, advancePaid, completed }

/// A payment-release row.
class PaymentRelease {
  const PaymentRelease({
    required this.id,
    required this.bookingId,
    this.customerName = '',
    this.customerAvatarUrl = '',
    this.stage = PaymentStage.pending,
    this.advanceAmount = 0,
    this.secondAmount = 0,
    this.totalAmount = 0,
    this.date = '',
    this.timeSlot = '',
  });

  factory PaymentRelease.fromJson(Map<String, dynamic> json) {
    return PaymentRelease(
      id: '${json['id'] ?? json['bookingId'] ?? ''}',
      bookingId: '${json['bookingId'] ?? ''}',
      customerName: '${json['customerName'] ?? json['guestName'] ?? ''}',
      customerAvatarUrl: '${json['customerAvatarUrl'] ?? ''}',
      // The API's revenue rows carry `paymentStatus` (paid / refunded …).
      stage: _stageFrom(
        '${json['stage'] ?? json['paymentStatus'] ?? json['status'] ?? ''}',
      ),
      advanceAmount: _toDouble(json['advanceAmount']) ?? 0,
      secondAmount:
          _toDouble(json['secondAmount'] ?? json['refundAmount']) ?? 0,
      totalAmount: _toDouble(json['totalAmount'] ?? json['grossAmount']) ?? 0,
      date: '${json['date'] ?? _shortDate(json['bookingDate'])}',
      timeSlot: '${json['timeSlot'] ?? json['paymentMethod'] ?? ''}',
    );
  }

  final String id;
  final String bookingId;
  final String customerName;
  final String customerAvatarUrl;
  final PaymentStage stage;
  final double advanceAmount;

  /// The balance due after the advance.
  final double secondAmount;
  final double totalAmount;
  final String date;
  final String timeSlot;

  bool get isCompleted => stage == PaymentStage.completed;

  /// Only a fully paid booking can be expanded into its breakdown.
  bool get canExpand => stage != PaymentStage.pending;

  static PaymentStage _stageFrom(String value) {
    return switch (value.toLowerCase()) {
      'advancepaid' || 'advance_paid' || 'advance' => PaymentStage.advancePaid,
      'completed' ||
      'paid' ||
      'captured' ||
      'refunded' ||
      'partially_refunded' => PaymentStage.completed,
      _ => PaymentStage.pending,
    };
  }
}

/// A query sent from the app's Customer Support page, with who sent it.
class SupportQuery {
  const SupportQuery({
    required this.id,
    required this.message,
    required this.status,
    required this.createdAt,
    required this.senderName,
    required this.senderEmail,
    required this.senderPhone,
    required this.senderRole,
    required this.senderDeleted,
    this.platform = '',
    this.resolvedAt,
  });

  factory SupportQuery.fromJson(Map<String, dynamic> json) {
    String text(String key) => '${json[key] ?? ''}';
    return SupportQuery(
      id: text('id'),
      message: text('message'),
      status: text('status'),
      createdAt:
          DateTime.tryParse(text('createdAt'))?.toLocal() ?? DateTime.now(),
      resolvedAt: DateTime.tryParse(text('resolvedAt'))?.toLocal(),
      senderName: text('senderName'),
      senderEmail: text('senderEmail'),
      senderPhone: text('senderPhone'),
      senderRole: text('senderRole'),
      senderDeleted: json['senderDeleted'] == true,
      platform: text('platform'),
    );
  }

  final String id;
  final String message;

  /// new | reviewed (reopened) | resolved.
  final String status;
  final DateTime createdAt;
  final DateTime? resolvedAt;
  final String senderName;
  final String senderEmail;
  final String senderPhone;

  /// normal (traveller) | partner | admin.
  final String senderRole;
  final bool senderDeleted;

  /// android | ios.
  final String platform;

  bool get isResolved => status == 'resolved';

  String get senderLabel => senderDeleted
      ? 'Deleted account'
      : senderName.isNotEmpty
      ? senderName
      : 'TripTriva user';

  String get roleLabel => switch (senderRole) {
    'partner' => 'Partner',
    'admin' => 'Admin',
    'normal' => 'Traveller',
    _ => '',
  };
}

/// A refund still owed to a guest (the automatic one failed).
class PendingRefund {
  const PendingRefund({
    required this.bookingId,
    required this.listingTitle,
    required this.guestName,
    required this.guestEmail,
    required this.guestPhone,
    required this.amountPaid,
    required this.refundAmount,
    this.bookingDate,
    this.cancelledAt,
    this.paymentMethod = '',
    this.paymentReference = '',
  });

  factory PendingRefund.fromJson(Map<String, dynamic> json) {
    String text(String key) => '${json[key] ?? ''}';
    double money(String key) =>
        json[key] is num ? (json[key] as num).toDouble() : 0;
    return PendingRefund(
      bookingId: text('bookingId'),
      listingTitle: text('listingTitle'),
      guestName: text('guestName'),
      guestEmail: text('guestEmail'),
      guestPhone: text('guestPhone'),
      amountPaid: money('amountPaid'),
      refundAmount: money('refundAmount'),
      bookingDate: DateTime.tryParse(text('bookingDate')),
      cancelledAt: DateTime.tryParse(text('cancelledAt'))?.toLocal(),
      paymentMethod: text('paymentMethod'),
      paymentReference: text('paymentReference'),
    );
  }

  final String bookingId;
  final String listingTitle;
  final String guestName;
  final String guestEmail;
  final String guestPhone;
  final double amountPaid;
  final double refundAmount;
  final DateTime? bookingDate;
  final DateTime? cancelledAt;
  final String paymentMethod;

  /// The Razorpay payment id ("pay_…") to refund against.
  final String paymentReference;

  bool get paidOnline => paymentReference.startsWith('pay_');
}
