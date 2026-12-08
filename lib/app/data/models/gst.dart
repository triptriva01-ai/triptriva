/// GST for partners: "Are you registered under GST?", the GSTIN check, and
/// the monthly GST & TCS report admins see.
library;

double _num(Object? value) => value is num ? value.toDouble() : 0;
String _text(Object? value) => value is String ? value : '';

/// GST state codes — the first two digits of a GSTIN — as the GST portal
/// lists them. Kept in step with the server's `GstStates`.
const gstStates = <String, String>{
  '35': 'Andaman and Nicobar Islands',
  '37': 'Andhra Pradesh',
  '12': 'Arunachal Pradesh',
  '18': 'Assam',
  '10': 'Bihar',
  '04': 'Chandigarh',
  '22': 'Chhattisgarh',
  '26': 'Dadra and Nagar Haveli and Daman and Diu',
  '07': 'Delhi',
  '30': 'Goa',
  '24': 'Gujarat',
  '06': 'Haryana',
  '02': 'Himachal Pradesh',
  '01': 'Jammu and Kashmir',
  '20': 'Jharkhand',
  '29': 'Karnataka',
  '32': 'Kerala',
  '38': 'Ladakh',
  '31': 'Lakshadweep',
  '23': 'Madhya Pradesh',
  '27': 'Maharashtra',
  '14': 'Manipur',
  '17': 'Meghalaya',
  '15': 'Mizoram',
  '13': 'Nagaland',
  '21': 'Odisha',
  '97': 'Other Territory',
  '34': 'Puducherry',
  '03': 'Punjab',
  '08': 'Rajasthan',
  '11': 'Sikkim',
  '33': 'Tamil Nadu',
  '36': 'Telangana',
  '16': 'Tripura',
  '09': 'Uttar Pradesh',
  '05': 'Uttarakhand',
  '19': 'West Bengal',
};

/// The GST state code for a state name typed elsewhere ("kerala" → "32"), if any.
String? gstStateCodeFor(String stateName) {
  final wanted = stateName.trim().toLowerCase();
  for (final entry in gstStates.entries) {
    if (entry.value.toLowerCase() == wanted) return entry.key;
  }
  return null;
}

final _gstinPattern = RegExp(
  r'^[0-9]{2}[A-Z]{5}[0-9]{4}[A-Z][1-9A-Z]Z[0-9A-Z]$',
);
const _gstinCharacters = '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ';

/// Null if [gstin] (upper-case) is a valid GSTIN registered in [stateCode];
/// otherwise what's wrong. The server checks the same.
String? gstinProblem(String gstin, String? stateCode) {
  if (!_gstinPattern.hasMatch(gstin)) {
    return 'Enter a valid 15-character GSTIN, like 32ABCDE1234F1Z5.';
  }
  final code = gstin.substring(0, 2);
  if (!gstStates.containsKey(code)) {
    return "The first two digits of this GSTIN aren't a GST state code.";
  }
  var sum = 0;
  for (var i = 0; i < 14; i++) {
    final product = _gstinCharacters.indexOf(gstin[i]) * (i.isEven ? 1 : 2);
    sum += product ~/ 36 + product % 36;
  }
  if (_gstinCharacters[(36 - sum % 36) % 36] != gstin[14]) {
    return "This GSTIN isn't valid — check it against your GST registration "
        'certificate.';
  }
  if (stateCode != null && stateCode != code) {
    return 'This GSTIN is registered in ${gstStates[code]}, not '
        '${gstStates[stateCode] ?? 'that state'}.';
  }
  return null;
}

/// A partner's answer to "Are you registered under GST?".
class GstRegistration {
  const GstRegistration({
    required this.registered,
    this.gstin = '',
    this.stateCode = '',
    this.stateName = '',
    this.updatedAt,
  });

  factory GstRegistration.fromJson(Map<String, dynamic> json) =>
      GstRegistration(
        registered: json['registered'] == true,
        gstin: _text(json['gstin']),
        stateCode: _text(json['stateCode']),
        stateName: _text(json['stateName']),
        updatedAt: json['updatedAt'] is String
            ? DateTime.tryParse(json['updatedAt'] as String)?.toLocal()
            : null,
      );

  static GstRegistration? tryParse(Object? json) => json is Map
      ? GstRegistration.fromJson(json.cast<String, dynamic>())
      : null;

  final bool registered;
  final String gstin;
  final String stateCode;
  final String stateName;
  final DateTime? updatedAt;

  /// "GST-registered · 32ABCDE1234F1Z5 (Kerala)" or "Not registered under GST".
  String get summary => registered
      ? [
          'GST-registered · $gstin',
          if (stateName.isNotEmpty) '($stateName)',
        ].join(' ')
      : 'Not registered under GST';
}

/// GET /api/partners/me/gst: the current answer (null until given) and
/// every earlier one, newest first.
class GstStatus {
  const GstStatus({this.current, this.history = const []});

  factory GstStatus.fromJson(Map<String, dynamic> json) => GstStatus(
    current: GstRegistration.tryParse(json['current']),
    history: json['history'] is List
        ? (json['history'] as List)
              .whereType<Map>()
              .map((e) => GstRegistration.fromJson(e.cast<String, dynamic>()))
              .toList()
        : const [],
  );

  final GstRegistration? current;
  final List<GstRegistration> history;
}

/// One partner (and GSTIN) in a month's GST & TCS report, or the totals.
class TaxReportRow {
  const TaxReportRow({
    required this.partnerName,
    required this.businessName,
    required this.gstin,
    required this.bookings,
    required this.cancellations,
    required this.bookingValue,
    required this.commission,
    required this.gstOnCommission,
    required this.tcs,
    required this.netPayout,
  });

  factory TaxReportRow.fromJson(Map<String, dynamic> json) => TaxReportRow(
    partnerName: _text(json['partnerName']),
    businessName: _text(json['businessName']),
    gstin: _text(json['gstin']),
    bookings: (json['bookings'] as num?)?.toInt() ?? 0,
    cancellations: (json['cancellations'] as num?)?.toInt() ?? 0,
    bookingValue: _num(json['bookingValue']),
    commission: _num(json['commission']),
    gstOnCommission: _num(json['gstOnCommission']),
    tcs: _num(json['tcs']),
    netPayout: _num(json['netPayout']),
  );

  final String partnerName;
  final String businessName;

  /// Empty for bookings of a partner not registered (or not yet answered).
  final String gstin;
  final int bookings;
  final int cancellations;
  final double bookingValue;
  final double commission;
  final double gstOnCommission;
  final double tcs;
  final double netPayout;

  String get title => businessName.isNotEmpty ? businessName : partnerName;
}

/// GET /api/admin/payouts/reports/gst-tcs?month=yyyy-MM.
class TaxReport {
  const TaxReport({
    required this.month,
    required this.rows,
    required this.totals,
  });

  factory TaxReport.fromJson(Map<String, dynamic> json) => TaxReport(
    month: _text(json['month']),
    rows: json['rows'] is List
        ? (json['rows'] as List)
              .whereType<Map>()
              .map((e) => TaxReportRow.fromJson(e.cast<String, dynamic>()))
              .toList()
        : const [],
    totals: TaxReportRow.fromJson(
      (json['totals'] as Map? ?? const {}).cast<String, dynamic>(),
    ),
  );

  final String month;
  final List<TaxReportRow> rows;
  final TaxReportRow totals;

  /// GSTIN-wise: the rows TCS was collected on (GST-registered partners).
  List<TaxReportRow> get tcsRows =>
      rows.where((row) => row.gstin.isNotEmpty).toList();
}
