import 'package:get/get.dart';

import '../constants/api_endpoints.dart';
import '../models/partner_activity.dart';
import '../models/partner_booking.dart';
import '../models/gst.dart';
import '../models/payout.dart';
import '../providers/api_client.dart';
import '../providers/api_exception.dart';
import '../providers/offline_cache.dart';

/// Partner portal — backed by `PartnersController` (`/api/partners`).
///
/// Everything under `/me/listings`, `/me/bookings` and `/me/revenue` needs the
/// partner role on the access token; `/me` and `apply` work for any user.
class PartnerService extends GetxService {
  final ApiClient _api = Get.find<ApiClient>();

  String? _cachedName;

  /// The partner's display name for the screen headers. Fetched once per app
  /// session; null if it can't be loaded (the header keeps its placeholder).
  Future<String?> displayName() async {
    if (_cachedName != null) return _cachedName;
    try {
      final user = (await getProfile())['user'];
      final name = user is Map ? '${user['name'] ?? ''}'.trim() : '';
      if (name.isNotEmpty) _cachedName = name;
    } catch (error) {
      Get.log('Partner name load failed: $error');
    }
    // Offline: the signed-in account's name as last seen.
    final saved = OfflineCache.maybe?.user?.name.trim() ?? '';
    return _cachedName ?? (saved.isEmpty ? null : saved);
  }

  /// Forget the cached name (on logout or after a profile edit).
  void clearCache() => _cachedName = null;

  Future<dynamic> apply(Map<String, dynamic> body) =>
      _api.postRequest(PartnerEndpoints.apply, body: body);

  /// `{panCheckAvailable, pan, panName, panVerifiedAt}` — pan is null until
  /// one is verified.
  Future<Map<String, dynamic>> getIdentity() async {
    final data = await _api.getRequest(PartnerEndpoints.identity);
    return (data as Map).cast<String, dynamic>();
  }

  /// Checks a PAN with the Income Tax Department. Throws [ApiException]
  /// with the reason (400) when it doesn't match, 429 after too many tries,
  /// 503 when checks aren't available. [dateOfBirth] is checked, not stored.
  Future<Map<String, dynamic>> verifyPan({
    required String pan,
    required String name,
    required DateTime dateOfBirth,
  }) async {
    final dob =
        '${dateOfBirth.year.toString().padLeft(4, '0')}-'
        '${dateOfBirth.month.toString().padLeft(2, '0')}-'
        '${dateOfBirth.day.toString().padLeft(2, '0')}';
    final data = await _api.postRequest(
      PartnerEndpoints.verifyPan,
      body: {'pan': pan, 'name': name, 'dateOfBirth': dob},
    );
    return (data as Map).cast<String, dynamic>();
  }

  /// `{url, expiresAt}`: the DigiLocker page where the partner shares their
  /// Aadhaar. Valid for 10 minutes.
  Future<Map<String, dynamic>> startAadhaar() async {
    final data = await _api.postRequest(PartnerEndpoints.startAadhaar);
    return (data as Map).cast<String, dynamic>();
  }

  /// The identity status after DigiLocker; `aadhaarPending` is true until
  /// the partner has finished there. Throws [ApiException] (400) with the
  /// reason when it was declined, expired or doesn't match the PAN.
  Future<Map<String, dynamic>> completeAadhaar() async {
    final data = await _api.postRequest(PartnerEndpoints.completeAadhaar);
    return (data as Map).cast<String, dynamic>();
  }

  /// `{user, isPartner, applicationStatus, rejectionReason, listingsTotal, …}`.
  Future<Map<String, dynamic>> getProfile() async {
    final data = await _api.getRequest(PartnerEndpoints.me);
    return (data as Map).cast<String, dynamic>();
  }

  /// The partner's listings, newest first. [status]: all, pending, accepted, rejected.
  Future<List<PartnerActivity>> getMyListings({String status = 'all'}) async {
    final rows = await _allPages(PartnerEndpoints.myListings, {
      'status': status,
    }, pageSize: 100);
    return rows.map(PartnerActivity.fromJson).toList();
  }

  Future<dynamic> createListing(Map<String, dynamic> body) =>
      _api.postRequest(PartnerEndpoints.myListings, body: body);

  /// Partial update — only the fields in [body] change.
  Future<dynamic> updateListing(String id, Map<String, dynamic> body) =>
      _api.putRequest(PartnerEndpoints.myListing(id), body: body);

  Future<dynamic> deleteListing(String id) =>
      _api.deleteRequest(PartnerEndpoints.myListing(id));

  /// Paid bookings on the partner's listings.
  /// [status]: all, upcoming, completed, cancelled.
  Future<List<PartnerBooking>> getMyBookings({
    String status = 'all',
    String? listingId,
  }) async {
    final rows = await _allPages(
      PartnerEndpoints.myBookings,
      {'status': status, 'listingId': listingId},
      // Bookings are served at most 50 a page (a larger limit falls back to 20).
      pageSize: 50,
    );
    return rows.map(PartnerBooking.fromJson).toList();
  }

  /// Checks the guest in with the code from their booking. 400 for a wrong
  /// code; 409 if it isn't for today, is already checked in, or is locked.
  Future<PartnerBooking> checkIn(String bookingId, String code) async {
    final data = await _api.postRequest(
      PartnerEndpoints.checkIn(bookingId),
      body: {'code': code},
    );
    return PartnerBooking.fromJson((data as Map).cast<String, dynamic>());
  }

  /// `{summary: {thisMonthTotal, growthPercent, yearTotal, …}, byListing: [...]}`.
  /// [days] sets how far back the daily `trend` goes (server default 30).
  Future<Map<String, dynamic>> getMyRevenue({int? days}) async {
    final data = await _api.getRequest(
      PartnerEndpoints.myRevenue,
      query: {'days': ?days},
    );
    return (data as Map).cast<String, dynamic>();
  }

  /// What TripTriva owes the partner: due now, upcoming, paid, and entries.
  Future<PayoutSummary> getMyPayouts({String? status}) async {
    final data = await _api.getRequest(
      PartnerEndpoints.myPayouts,
      query: {'status': ?status, 'limit': 50},
    );
    return PayoutSummary.fromJson((data as Map).cast<String, dynamic>());
  }

  /// Where payouts go; null until the partner adds it.
  Future<PayoutAccount?> getPayoutAccount() async {
    final data = await _api.getRequest(PartnerEndpoints.payoutAccount);
    return data is Map
        ? PayoutAccount.fromJson(data.cast<String, dynamic>())
        : null;
  }

  /// "Bank · Branch" for an IFSC, or null if no branch has it.
  Future<String?> lookupIfsc(String ifsc) async {
    try {
      final data = await _api.getRequest(PartnerEndpoints.ifsc(ifsc));
      if (data is! Map) return null;
      return [
        data['bank'],
        data['branch'],
      ].whereType<String>().where((part) => part.trim().isNotEmpty).join(' · ');
    } on ApiException catch (error) {
      if (error.statusCode == 404) return null;
      rethrow;
    }
  }

  /// Verifies the account with the bank and saves it; returns it as stored
  /// (number masked, verificationStatus "verified" or "pending").
  Future<PayoutAccount> setPayoutAccount(PayoutAccount account) async {
    final data = await _api.putRequest(
      PartnerEndpoints.payoutAccount,
      body: account.toJson(),
    );
    return PayoutAccount.fromJson((data as Map).cast<String, dynamic>());
  }

  /// The partner's GST answer (null until given) and its history.
  Future<GstStatus> getGst() async {
    final data = await _api.getRequest(PartnerEndpoints.gst);
    return GstStatus.fromJson((data as Map).cast<String, dynamic>());
  }

  /// Answers or changes "Are you registered under GST?". Applies to
  /// bookings paid from now on.
  Future<GstStatus> setGst({
    required bool registered,
    String? gstin,
    String? stateCode,
  }) async {
    final data = await _api.putRequest(
      PartnerEndpoints.gst,
      body: {
        'registered': registered,
        if (registered) 'gstin': gstin,
        if (registered) 'gstState': stateCode,
      },
    );
    return GstStatus.fromJson((data as Map).cast<String, dynamic>());
  }

  /// Adds a walk-in booking; returns the created booking (with `checkInCode`).
  Future<Map<String, dynamic>> createManualBooking({
    required String listingId,
    required DateTime date,
    required String guestName,
    String? guestPhone,
    String? slotId,
    int pax = 1,
  }) async {
    final data = await _api.postRequest(
      PartnerEndpoints.manualBooking,
      body: {
        'listingId': listingId,
        'date': _day(date),
        'guestName': guestName,
        'guestPhone': ?guestPhone,
        'slotId': ?slotId,
        'pax': pax,
      },
    );
    return (data as Map).cast<String, dynamic>();
  }

  /// The listing's calendar from [from] to [to] (inclusive, at most 366 days).
  Future<Map<String, dynamic>> getAvailability(
    String listingId,
    DateTime from,
    DateTime to,
  ) async {
    final data = await _api.getRequest(
      PartnerEndpoints.availability(listingId),
      query: {'from': _day(from), 'to': _day(to)},
    );
    return (data as Map).cast<String, dynamic>();
  }

  /// Opens or closes a run of dates. [totalUnits] is required to open a date
  /// that was never set up (it has no capacity yet). 409 if a change would
  /// drop a day below what's already booked — nothing is saved in that case.
  Future<dynamic> setAvailability(
    String listingId, {
    required DateTime from,
    required DateTime to,
    required bool isAvailable,
    int? totalUnits,
  }) => _api.putRequest(
    PartnerEndpoints.availability(listingId),
    body: {
      'from': _day(from),
      'to': _day(to),
      'isAvailable': isAvailable,
      'totalUnits': ?totalUnits,
    },
  );

  static String _day(DateTime day) =>
      '${day.year}-${day.month.toString().padLeft(2, '0')}'
      '-${day.day.toString().padLeft(2, '0')}';

  /// Follows `hasNextPage` so the screens see every row. Capped, so a runaway
  /// account can't make a screen load forever.
  Future<List<Map<String, dynamic>>> _allPages(
    String path,
    Map<String, dynamic> query, {
    required int pageSize,
    int maxPages = 20,
  }) async {
    final rows = <Map<String, dynamic>>[];
    for (var page = 1; page <= maxPages; page++) {
      final data = await _api.getRequest(
        path,
        query: {...query, 'page': page, 'limit': pageSize},
      );
      rows.addAll(_items(data));
      if (data is! Map || data['hasNextPage'] != true) break;
    }
    return rows;
  }

  /// Paged responses wrap rows in `items`.
  static List<Map<String, dynamic>> _items(dynamic data) {
    final items = data is Map ? data['items'] : data;
    return items is List
        ? items.whereType<Map>().map((e) => e.cast<String, dynamic>()).toList()
        : const [];
  }
}
