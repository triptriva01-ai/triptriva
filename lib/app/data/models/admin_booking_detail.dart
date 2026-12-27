import 'payout.dart';

double _num(Object? value) => value is num ? value.toDouble() : 0;
String _text(Object? value) => value == null ? '' : '$value';
DateTime? _time(Object? value) =>
    value is String ? DateTime.tryParse(value)?.toLocal() : null;

/// A booked calendar day: kept as stored rather than shifted to local time.
DateTime? _day(Object? value) =>
    value is String ? DateTime.tryParse(value) : null;

Map<String, dynamic> _map(Object? value) =>
    value is Map ? value.cast<String, dynamic>() : const {};

/// Someone on a booking — the guest or the partner.
class BookingPerson {
  const BookingPerson({
    this.id = '',
    this.name = '',
    this.email = '',
    this.phone = '',
  });

  factory BookingPerson.fromJson(Map<String, dynamic> json) => BookingPerson(
    id: _text(json['id']),
    name: _text(json['name']),
    email: _text(json['email']),
    phone: _text(json['phone']),
  );

  final String id;
  final String name;
  final String email;
  final String phone;
}

/// `GET /api/admin/bookings/{id}` — one booking in full, with who booked it,
/// whose listing it is, and what the partner is owed for it.
class AdminBookingDetail {
  const AdminBookingDetail({
    required this.id,
    required this.status,
    required this.paymentStatus,
    required this.source,
    required this.listingId,
    required this.listingTitle,
    required this.listingType,
    required this.city,
    required this.coverImage,
    required this.date,
    this.nights = 1,
    required this.slotStart,
    required this.slotEnd,
    required this.pax,
    required this.units,
    required this.priceUnit,
    required this.unitPrice,
    required this.quantity,
    required this.basePrice,
    required this.listingDiscount,
    required this.couponCode,
    required this.couponDiscount,
    this.bookingFee = 0,
    this.serviceFee = 0,
    this.serviceFeeGst = 0,
    this.stayGst = 0,
    required this.finalAmount,
    required this.paymentMethod,
    required this.paymentProvider,
    required this.transactionId,
    required this.amountPaid,
    required this.paidAt,
    required this.cancelledAt,
    required this.cancelReason,
    required this.cancelPolicy,
    required this.refundPercent,
    required this.refundAmount,
    required this.refundStatus,
    required this.refundedAt,
    required this.checkedInAt,
    required this.createdAt,
    required this.guest,
    required this.partner,
    required this.payouts,
  });

  factory AdminBookingDetail.fromJson(Map<String, dynamic> json) {
    final booking = _map(json['booking']);
    final listing = _map(booking['listing']);
    final pricing = _map(booking['pricing']);
    final payment = _map(booking['payment']);
    final cancellation = _map(booking['cancellation']);
    final payouts = json['payouts'];

    return AdminBookingDetail(
      id: _text(booking['id']),
      status: _text(booking['status']),
      paymentStatus: _text(booking['paymentStatus']),
      source: _text(json['source']),
      listingId: _text(booking['listingId']),
      listingTitle: _text(listing['title']),
      listingType: _text(listing['type']),
      city: _text(listing['city']),
      coverImage: _text(listing['coverImage']),
      date: _day(booking['date']),
      nights: (booking['nights'] as num?)?.toInt() ?? 1,
      slotStart: _text(listing['slotStartTime']),
      slotEnd: _text(listing['slotEndTime']),
      pax: (booking['pax'] as num?)?.toInt() ?? 0,
      units: (booking['units'] as num?)?.toInt() ?? 0,
      priceUnit: _text(pricing['priceUnit']),
      unitPrice: _num(pricing['unitPrice']),
      quantity: (pricing['quantity'] as num?)?.toInt() ?? 0,
      basePrice: _num(pricing['basePrice']),
      listingDiscount: _num(pricing['listingDiscount']),
      couponCode: _text(pricing['couponCode']),
      couponDiscount: _num(pricing['couponDiscount']),
      bookingFee: _num(pricing['bookingFee']),
      serviceFee: _num(pricing['serviceFee']),
      serviceFeeGst: _num(pricing['serviceFeeGst']),
      stayGst: _num(pricing['stayGst']),
      finalAmount: _num(pricing['finalAmount']),
      paymentMethod: _text(payment['method']),
      paymentProvider: _text(payment['provider']),
      transactionId: _text(payment['transactionId']),
      amountPaid: _num(payment['amountPaid']),
      paidAt: _time(payment['paidAt']),
      cancelledAt: _time(cancellation['cancelledAt']),
      cancelReason: _text(cancellation['reason']),
      cancelPolicy: _text(cancellation['policy']),
      refundPercent: (cancellation['refundPercent'] as num?)?.toInt() ?? 0,
      refundAmount: _num(cancellation['refundAmount']),
      refundStatus: _text(cancellation['refundStatus']),
      refundedAt: _time(cancellation['refundedAt']),
      checkedInAt: _time(booking['checkedInAt']),
      createdAt: _time(booking['createdAt']),
      guest: BookingPerson.fromJson(_map(json['guest'])),
      partner: json['partner'] is Map
          ? BookingPerson.fromJson(_map(json['partner']))
          : null,
      payouts: payouts is List
          ? payouts
                .whereType<Map>()
                .map((e) => PayoutEntry.fromJson(e.cast()))
                .toList()
          : const [],
    );
  }

  final String id;

  /// pending_payment / confirmed / completed / cancelled / expired.
  final String status;

  /// pending / paid / refund_pending / refunded / non_refundable / …
  final String paymentStatus;

  /// app / manual (a walk-in the partner recorded).
  final String source;

  final String listingId;
  final String listingTitle;
  final String listingType;
  final String city;
  final String coverImage;

  final DateTime? date;

  /// Nights stayed; 1 for activities and one-night stays.
  final int nights;

  /// The day a stay's guest leaves.
  DateTime? get checkOutDate {
    final d = date;
    return d == null ? null : DateTime(d.year, d.month, d.day + nights);
  }

  final String slotStart;
  final String slotEnd;
  final int pax;
  final int units;

  final String priceUnit;
  final double unitPrice;
  final int quantity;
  final double basePrice;
  final double listingDiscount;
  final String couponCode;
  final double couponDiscount;

  /// Booking fee the guest paid on top (0 under the current pricing).
  final double bookingFee;

  /// TripTriva's commission (already inside the prices) and the GST on it
  /// (added on top).
  final double serviceFee;
  final double serviceFeeGst;

  /// GST on the accommodation (stays, overnight houseboats), kept by TripTriva.
  final double stayGst;
  final double finalAmount;

  final String paymentMethod;
  final String paymentProvider;
  final String transactionId;
  final double amountPaid;
  final DateTime? paidAt;

  final DateTime? cancelledAt;
  final String cancelReason;
  final String cancelPolicy;
  final int refundPercent;
  final double refundAmount;

  /// pending / processed; empty when nothing is owed.
  final String refundStatus;
  final DateTime? refundedAt;

  final DateTime? checkedInAt;
  final DateTime? createdAt;

  final BookingPerson guest;

  /// Null when the booking has no partner on record.
  final BookingPerson? partner;

  /// The partner's advance, balance and adjustments, oldest first.
  final List<PayoutEntry> payouts;

  bool get isWalkIn => source == 'manual';
  bool get isCancelled => cancelledAt != null;

  /// What counts as revenue, as on the Revenue screen: paid minus the
  /// refund owed (paid out or not).
  double get netAmount => amountPaid - refundAmount;
}
