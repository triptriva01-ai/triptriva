import 'package:get/get.dart';

import '../constants/api_endpoints.dart';
import '../providers/api_client.dart';

/// Admin panel — covers Revenue, Activities, Users and Profile sheets
/// (`Admin Revenue`, `Admin Activities`, `Admin Users`, `Admin Profile`).
class AdminService extends GetxService {
  final ApiClient _api = Get.find<ApiClient>();

  // ---- Revenue dashboard (Page 1) ----------------------------------------
  Future<dynamic> revenueSummary() =>
      _api.getRequest(AdminRevenueEndpoints.summary);

  /// Income per day for the last [days] days (India time), oldest first.
  Future<dynamic> revenueGrowthCurve({int? days}) => _api.getRequest(
    AdminRevenueEndpoints.growthCurve,
    query: {'days': ?days},
  );

  Future<dynamic> revenueCategories() =>
      _api.getRequest(AdminRevenueEndpoints.categories);

  Future<dynamic> revenueBookings({Map<String, dynamic>? query}) =>
      _api.getRequest(AdminRevenueEndpoints.bookings, query: query);

  // ---- Activities management (Page 2) ------------------------------------
  /// All activities. Filter: status (accepted/pending), category, page, limit.
  Future<dynamic> getActivities({Map<String, dynamic>? query}) =>
      _api.getRequest(AdminActivityEndpoints.activities, query: query);

  Future<dynamic> activityAnalytics() =>
      _api.getRequest(AdminActivityEndpoints.analytics);

  Future<dynamic> getActivity(String id) =>
      _api.getRequest(AdminActivityEndpoints.detail(id));

  Future<dynamic> acceptActivity(String id) =>
      _api.putRequest(AdminActivityEndpoints.accept(id));

  Future<dynamic> rejectActivity(String id, {String? reason}) => _api
      .putRequest(AdminActivityEndpoints.reject(id), body: {'reason': ?reason});

  // ---- Users management (Page 3) -----------------------------------------
  /// All users. Filter: type (all/partner/normal), page, limit.
  Future<dynamic> getUsers({Map<String, dynamic>? query}) =>
      _api.getRequest(AdminUserEndpoints.users, query: query);

  Future<dynamic> getUser(String id) =>
      _api.getRequest(AdminUserEndpoints.detail(id));

  /// Activate / deactivate a user account. status: active/inactive.
  Future<dynamic> setUserStatus(String id, String status) =>
      _api.putRequest(AdminUserEndpoints.status(id), body: {'status': status});

  Future<dynamic> deleteUser(String id) =>
      _api.deleteRequest(AdminUserEndpoints.delete(id));

  Future<dynamic> getUserDetail(String id) =>
      _api.getRequest(AdminUserEndpoints.detail(id));

  // ---- Partner applications ----------------------------------------------
  /// status: pending (default) / approved / rejected / all. Oldest first.
  Future<dynamic> getPartnerApplications({
    String status = 'pending',
    int page = 1,
    int limit = 50,
  }) => _api.getRequest(
    AdminPartnerApplicationEndpoints.applications,
    query: {'status': status, 'page': page, 'limit': limit},
  );

  Future<dynamic> approvePartnerApplication(String id) =>
      _api.putRequest(AdminPartnerApplicationEndpoints.approve(id));

  Future<dynamic> rejectPartnerApplication(String id, {String? reason}) =>
      _api.putRequest(
        AdminPartnerApplicationEndpoints.reject(id),
        body: {'reason': ?reason},
      );

  // ---- Partner payouts ---------------------------------------------------
  Future<dynamic> getPayouts() => _api.getRequest(AdminPayoutEndpoints.payouts);

  /// Automatic payouts: on/off and the latest transfers sent through Cashfree.
  Future<dynamic> getPayoutTransfers({int limit = 20}) => _api.getRequest(
    AdminPayoutEndpoints.transfers,
    query: {'limit': limit},
  );

  Future<dynamic> getPartnerPayouts(
    String partnerId, {
    String? status,
    int page = 1,
    int limit = 50,
  }) => _api.getRequest(
    AdminPayoutEndpoints.partner(partnerId),
    query: {'status': ?status, 'page': page, 'limit': limit},
  );

  /// [amount] is the "due now" figure shown — the server refuses a stale one.
  Future<dynamic> settlePayout(
    String partnerId, {
    required String reference,
    required double amount,
  }) => _api.postRequest(
    AdminPayoutEndpoints.settle(partnerId),
    body: {'reference': reference, 'amount': amount},
  );

  /// Commission, GST on commission and TCS for [month] (`yyyy-MM`).
  Future<dynamic> getTaxReport(String month) =>
      _api.getRequest(AdminPayoutEndpoints.taxReport, query: {'month': month});

  /// Payout accounts waiting for the team to verify them.
  Future<dynamic> getPendingPayoutAccounts() =>
      _api.getRequest(AdminPayoutEndpoints.pendingAccounts);

  /// Marks an account verified, or rejects it with a reason.
  Future<dynamic> reviewPayoutAccount(
    String partnerId, {
    required String reference,
    required bool approve,
    String? registeredName,
    String? reason,
  }) => _api.postRequest(
    AdminPayoutEndpoints.reviewAccount(partnerId),
    body: {
      'reference': reference,
      'approve': approve,
      if (registeredName != null && registeredName.isNotEmpty)
        'registeredName': registeredName,
      if (reason != null && reason.isNotEmpty) 'reason': reason,
    },
  );

  // ---- Refunds -----------------------------------------------------------
  Future<dynamic> getBooking(String id) =>
      _api.getRequest(AdminBookingEndpoints.detail(id));

  Future<dynamic> getPendingRefunds() =>
      _api.getRequest(AdminBookingEndpoints.pendingRefunds);

  Future<dynamic> settleRefund(String bookingId, {String? manualReference}) =>
      _api.putRequest(
        AdminBookingEndpoints.refund(bookingId),
        body: {'manualReference': ?manualReference},
      );

  // ---- Broadcast ---------------------------------------------------------
  /// Returns `{audience, recipients}`. There is no undo.
  Future<dynamic> broadcast(Map<String, dynamic> body) =>
      _api.postRequest(AdminProfileEndpoints.broadcast, body: body);

  // ---- Profile & notifications (Page 4) ----------------------------------
  Future<dynamic> getProfile() =>
      _api.getRequest(AdminProfileEndpoints.profile);

  Future<dynamic> updateProfile(Map<String, dynamic> body) =>
      _api.putRequest(AdminProfileEndpoints.profile, body: body);

  Future<dynamic> updateProfileImage(String filePath) => _api.uploadFile(
    AdminProfileEndpoints.profileImage,
    filePath: filePath,
    fieldName: 'image',
  );

  Future<dynamic> removeProfileImage() =>
      _api.deleteRequest(AdminProfileEndpoints.profileImage);

  Future<dynamic> getLanguage() =>
      _api.getRequest(AdminProfileEndpoints.language);

  Future<dynamic> setLanguage(String languageCode) => _api.putRequest(
    AdminProfileEndpoints.language,
    body: {'languageCode': languageCode},
  );

  Future<dynamic> getNotifications() =>
      _api.getRequest(AdminProfileEndpoints.notifications);

  Future<dynamic> markNotificationRead(String id) =>
      _api.putRequest(AdminProfileEndpoints.notificationRead(id));

  /// The bytes of a partner's private document (ID or licence).
  Future<List<int>> getPartnerDocument(String reference) =>
      _api.getBytes(AdminPartnerApplicationEndpoints.document(reference));

  // ---- Customer support queries -------------------------------------------
  Future<dynamic> getSupportQueries({String status = 'open', int page = 1}) =>
      _api.getRequest(
        AdminSupportEndpoints.queries,
        query: {'status': status, 'page': page, 'limit': 50},
      );

  Future<dynamic> setSupportQueryResolved(
    String id, {
    required bool resolved,
  }) => _api.postRequest(
    AdminSupportEndpoints.status(id),
    body: {'resolved': resolved},
  );
}
