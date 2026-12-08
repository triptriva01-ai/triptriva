import 'package:get/get.dart';

import '../../../data/models/admin_models.dart'
    show RevenuePoint, RevenueSummary;
import '../../../data/models/partner_booking.dart';
import '../../../data/providers/api_exception.dart';
import '../../../data/services/partner_service.dart';
import '../../../routes/app_pages.dart';
import '../../../widgets/partner/partner_bottom_nav.dart';

/// One payout line on the revenue list.
class RevenueEntry {
  const RevenueEntry({
    required this.customerName,
    required this.listingName,
    required this.amount,
    required this.date,
  });

  final String customerName;
  final String listingName;
  final double amount;
  final String date;
}

/// Partner-side Page 04 — Revenue.
class RevenueController extends GetxController {
  final PartnerService _partnerService = Get.find<PartnerService>();

  final partnerName = 'Partner'.obs;
  final isLoading = false.obs;
  final currentTab = PartnerBottomNav.revenue.obs;

  /// This month, this year, and the month's change against the same days
  /// of last month — the same figures as the admin dashboard, over this
  /// partner's listings.
  final summary = const RevenueSummary().obs;

  /// Income per day over the chosen range, oldest first.
  final curve = <RevenuePoint>[].obs;

  /// Income over the same number of days just before [curve].
  final previousCurveTotal = RxnDouble();

  /// The chart's range, in days: one of [curveRanges].
  final curveDays = 30.obs;
  final isCurveLoading = false.obs;

  static const curveRanges = <int>[7, 30, 90];

  final entries = <RevenueEntry>[].obs;

  /// Collapses the booking list to the first few rows.
  final isExpanded = false.obs;

  static const _collapsedCount = 3;

  List<RevenueEntry> get visibleEntries => isExpanded.value
      ? entries.toList()
      : entries.take(_collapsedCount).toList();

  bool get hasMoreEntries => entries.length > _collapsedCount;

  @override
  void onInit() {
    super.onInit();
    _partnerService.displayName().then((name) {
      if (name != null) partnerName.value = name;
    });
    loadRevenue();
  }

  /// Totals from /me/revenue; the chart is this year's split by listing; the
  /// list is the latest paid bookings (amounts are what the guest paid, not a
  /// payout — no platform commission is defined yet).
  Future<void> loadRevenue() async {
    isLoading.value = true;
    try {
      final results = await Future.wait([
        // Twice the range: the earlier half is what it's compared with.
        _partnerService.getMyRevenue(days: curveDays.value * 2),
        _partnerService.getMyBookings(),
      ]);
      final data = results[0] as Map<String, dynamic>;
      final bookings = results[1] as List<PartnerBooking>;

      final summary = data['summary'];
      if (summary is Map) {
        this.summary.value = RevenueSummary.fromJson(summary.cast());
      }
      _setCurve(data['trend']);

      entries.assignAll(
        bookings
            .where((booking) => !booking.isCancelled)
            .map(
              (booking) => RevenueEntry(
                customerName: booking.guestName,
                listingName: booking.listingTitle,
                amount: booking.amount,
                date: booking.dateLabel,
              ),
            ),
      );
    } on ApiException catch (error) {
      Get.log('Partner revenue load failed: $error');
      _reset();
      Get.snackbar(
        'Revenue',
        error.message,
        snackPosition: SnackPosition.BOTTOM,
      );
    } finally {
      isLoading.value = false;
    }
  }

  /// Splits a 2×range series into the range itself and the total before it.
  void _setCurve(dynamic trend) {
    final all = trend is List
        ? trend
              .whereType<Map>()
              .map((e) => RevenuePoint.fromJson(e.cast()))
              .toList()
        : <RevenuePoint>[];
    final days = curveDays.value;
    if (all.length > days) {
      final split = all.length - days;
      previousCurveTotal.value = all
          .take(split)
          .fold<double>(0, (sum, point) => sum + point.value);
      curve.assignAll(all.skip(split));
    } else {
      previousCurveTotal.value = null;
      curve.assignAll(all);
    }
  }

  Future<void> selectCurveRange(int days) async {
    if (days == curveDays.value || isCurveLoading.value) return;
    curveDays.value = days;
    isCurveLoading.value = true;
    try {
      final data = await _partnerService.getMyRevenue(days: days * 2);
      _setCurve(data['trend']);
    } on ApiException catch (error) {
      Get.snackbar(
        'Revenue',
        error.message,
        snackPosition: SnackPosition.BOTTOM,
      );
    } finally {
      isCurveLoading.value = false;
    }
  }

  void _reset() {
    summary.value = const RevenueSummary();
    curve.clear();
    previousCurveTotal.value = null;
    entries.clear();
  }

  /// Groups digits the Indian way: 2,84,500 rather than 284,500.
  static String formatRupees(double amount) {
    final whole = amount.round().toString();
    if (whole.length <= 3) {
      return '₹$whole';
    }
    final last3 = whole.substring(whole.length - 3);
    var rest = whole.substring(0, whole.length - 3);
    final groups = <String>[];
    while (rest.length > 2) {
      groups.insert(0, rest.substring(rest.length - 2));
      rest = rest.substring(0, rest.length - 2);
    }
    if (rest.isNotEmpty) {
      groups.insert(0, rest);
    }
    return '₹${groups.join(',')},$last3';
  }

  void toggleExpanded() => isExpanded.toggle();

  void openNotifications() => Get.toNamed(Routes.PARTNER_NOTIFICATIONS);

  void openProfile() => Get.toNamed(Routes.PARTNER_PROFILE);

  void onTabSelected(int index) {
    if (index == currentTab.value) {
      return;
    }
    switch (index) {
      case PartnerBottomNav.reservations:
        Get.offNamed(Routes.PARTNER_DASHBOARD);
      case PartnerBottomNav.quickUpdates:
        Get.offNamed(Routes.PARTNER_QUICK_UPDATES);
      case PartnerBottomNav.myBusiness:
        Get.offNamed(Routes.PARTNER_MY_BUSINESS);
    }
  }
}
