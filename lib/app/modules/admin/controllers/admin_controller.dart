import 'package:flutter/material.dart';
import '../../../theme/app_theme.dart';
import 'package:get/get.dart';

import '../../../data/models/admin_models.dart';
import '../../../data/models/user.dart';
import '../../../data/providers/api_exception.dart';
import '../../../data/services/admin_service.dart';
import '../../../routes/app_pages.dart';
import '../constants/admin_constants.dart';
import '../views/admin_activity_review_view.dart' show ActivityDecision;
import '../widgets/admin_nav.dart';

/// Shared behaviour for every admin tab: the bottom navigation and error
/// reporting.
abstract class AdminBaseController extends GetxController {
  final AdminService adminService = Get.find<AdminService>();

  /// Which bottom-nav destination this screen is.
  int get tabIndex;

  late final currentTab = tabIndex.obs;

  static const _routes = <String>[
    Routes.ADMIN_REVENUE,
    Routes.ADMIN_ACTIVITIES,
    Routes.ADMIN_PAYMENTS,
    Routes.ADMIN_USERS,
    Routes.ADMIN_PROFILE,
  ];

  void onTabSelected(int index) {
    if (index == currentTab.value) return;
    Get.offNamed(_routes[index]);
  }

  /// The rows of a page (`{items: [...]}`) or a bare list.
  static List<dynamic> _items(dynamic data) {
    final items = data is Map ? data['items'] : data;
    return items is List ? items : const [];
  }

  /// Shown when a load fails, instead of the stale or sample rows.
  final errorMessage = ''.obs;

  void showError(ApiException error) {
    errorMessage.value = error.message;
    Get.snackbar(
      AdminStrings.errorTitle,
      error.message,
      duration: AdminDurations.snackbar,
      snackPosition: SnackPosition.BOTTOM,
    );
  }

  /// Indian digit grouping: ₹1,21,500.
  static String formatRupees(double amount) {
    final whole = amount.round().abs().toString();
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
}

// ── Revenue ───────────────────────────────────────────────────────────

class AdminRevenueController extends AdminBaseController {
  @override
  int get tabIndex => AdminNav.revenue;

  final summary = const RevenueSummary().obs;

  /// Income per day over the chosen range, oldest first.
  final curve = <RevenuePoint>[].obs;

  /// Income over the same number of days just before [curve] — what its
  /// growth compares with. Null when the server didn't send that far back.
  final previousCurveTotal = RxnDouble();

  /// The chart's range, in days: one of [curveRanges].
  final curveDays = 30.obs;
  final isCurveLoading = false.obs;

  static const curveRanges = <int>[7, 30, 90];
  final categories = <({String label, double value})>[].obs;
  final bookings = <AdminBooking>[].obs;
  final isLoading = false.obs;
  final selectedCategory = 0.obs;

  static const categoryFilters = <String>[
    AdminStrings.filterAll,
    AdminStrings.filterHouseBoat,
    AdminStrings.filterStay,
    AdminStrings.filterAdventure,
  ];

  /// What the API expects for each of [categoryFilters].
  static const categoryTypes = <String>['', 'houseboat', 'stay', 'adventure'];

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    isLoading.value = true;
    try {
      final results = await Future.wait([
        adminService.revenueSummary(),
        // Twice the range: the earlier half is what it's compared with.
        adminService.revenueGrowthCurve(days: curveDays.value * 2),
        adminService.revenueCategories(),
        adminService.revenueBookings(query: _bookingQuery()),
      ]);

      if (results[0] is Map<String, dynamic>) {
        summary.value = RevenueSummary.fromJson(
          results[0] as Map<String, dynamic>,
        );
      }
      _setCurve(results[1]);
      categories.assignAll(_categories(results[2]));
      bookings.assignAll(_bookings(results[3]));
    } on ApiException catch (error) {
      Get.log('Admin revenue load failed: $error');
      showError(error);
    } finally {
      isLoading.value = false;
    }
  }

  Map<String, dynamic>? _bookingQuery() {
    final index = selectedCategory.value;
    if (index == 0) return null;
    return {'category': categoryTypes[index]};
  }

  List<RevenuePoint> _points(dynamic data) {
    data = data is Map ? data['items'] : data;
    if (data is! List) return const [];
    return data
        .whereType<Map<String, dynamic>>()
        .map(RevenuePoint.fromJson)
        .toList();
  }

  /// Splits a 2×range series into the range itself and the total before it.
  void _setCurve(dynamic data) {
    final all = _points(data);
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
      _setCurve(await adminService.revenueGrowthCurve(days: days * 2));
    } on ApiException catch (error) {
      showError(error);
    } finally {
      isCurveLoading.value = false;
    }
  }

  List<({String label, double value})> _categories(dynamic data) {
    data = data is Map ? data['items'] : data;
    if (data is! List) return const [];
    return data.whereType<Map<String, dynamic>>().map((json) {
      return (
        label:
            '${json['label'] ?? json['displayName'] ?? json['category'] ?? ''}',
        value: (json['value'] ?? json['amount']) is num
            ? ((json['value'] ?? json['amount']) as num).toDouble()
            : 0.0,
      );
    }).toList();
  }

  List<AdminBooking> _bookings(dynamic data) {
    data = data is Map ? data['items'] : data;
    if (data is! List) return const [];
    return data
        .whereType<Map<String, dynamic>>()
        .map(AdminBooking.fromJson)
        .toList();
  }

  void selectCategory(int index) {
    if (index == selectedCategory.value) return;
    selectedCategory.value = index;
    load();
  }

  void openBooking(AdminBooking booking) =>
      Get.toNamed(Routes.ADMIN_BOOKING, arguments: booking);
}

// ── Activities ────────────────────────────────────────────────────────

class AdminActivitiesController extends AdminBaseController {
  @override
  int get tabIndex => AdminNav.activities;

  final activities = <AdminActivitySubmission>[].obs;
  final categories = <({String label, double value})>[].obs;
  final isLoading = false.obs;

  /// False shows the Accepted tab, true the Pending tab.
  final showPending = false.obs;
  final selectedCategory = 0.obs;

  static const categoryFilters = AdminRevenueController.categoryFilters;
  static const categoryTypes = AdminRevenueController.categoryTypes;

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    isLoading.value = true;
    try {
      final results = await Future.wait([
        adminService.getActivities(
          query: {
            'status': showPending.value ? 'pending' : 'accepted',
            if (selectedCategory.value > 0)
              'category': categoryTypes[selectedCategory.value],
          },
        ),
        adminService.activityAnalytics(),
      ]);

      final page = results[0];
      final list = page is Map ? page['items'] : page;
      activities.assignAll(
        list is List
            ? list.whereType<Map<String, dynamic>>().map(
                AdminActivitySubmission.fromJson,
              )
            : const <AdminActivitySubmission>[],
      );

      // `{total, categories: [{displayName, count}]}`.
      final analytics = results[1];
      final shares = analytics is Map ? analytics['categories'] : analytics;
      if (shares is List) {
        categories.assignAll(
          shares.whereType<Map<String, dynamic>>().map((json) {
            final value = json['value'] ?? json['count'];
            return (
              label: '${json['label'] ?? json['displayName'] ?? ''}',
              value: value is num ? value.toDouble() : 0.0,
            );
          }),
        );
      }
    } on ApiException catch (error) {
      Get.log('Admin activities load failed: $error');
      showError(error);
    } finally {
      isLoading.value = false;
    }
  }

  void showAccepted() {
    if (!showPending.value) return;
    showPending.value = false;
    load();
  }

  void showPendingTab() {
    if (showPending.value) return;
    showPending.value = true;
    load();
  }

  void selectCategory(int index) {
    if (index == selectedCategory.value) return;
    selectedCategory.value = index;
    load();
  }

  /// Approving removes the row from the pending list straight away, and puts
  /// it back if the request fails.
  Future<void> accept(AdminActivitySubmission activity) =>
      _review(activity, accepted: true);

  Future<void> reject(AdminActivitySubmission activity) =>
      _review(activity, accepted: false);

  Future<void> _review(
    AdminActivitySubmission activity, {
    required bool accepted,
  }) async {
    final index = activities.indexWhere((item) => item.id == activity.id);
    if (index < 0) return;

    final removed = activities.removeAt(index);
    try {
      if (accepted) {
        await adminService.acceptActivity(activity.id);
      } else {
        await adminService.rejectActivity(activity.id);
      }
    } on ApiException catch (error) {
      Get.log('Activity review failed: $error');
      activities.insert(index, removed);
      Get.snackbar(
        AdminStrings.errorTitle,
        error.message,
        duration: AdminDurations.snackbar,
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  /// Opens the submission as its product page; Reject / Accept there comes
  /// back here so the list updates the same way as the inline buttons.
  Future<void> openActivity(AdminActivitySubmission activity) async {
    final decision = await Get.toNamed(
      Routes.ADMIN_ACTIVITY_REVIEW,
      arguments: activity,
    );
    switch (decision) {
      case ActivityDecision.accept:
        await accept(activity);
      case ActivityDecision.reject:
        await reject(activity);
    }
  }
}

// ── Payment release ───────────────────────────────────────────────────

class AdminPaymentsController extends AdminBaseController {
  @override
  int get tabIndex => AdminNav.payment;

  final payments = <PaymentRelease>[].obs;
  final isLoading = false.obs;

  /// False sorts by user, true by date.
  final sortByDate = false.obs;

  /// The row currently showing its breakdown.
  final expandedId = ''.obs;

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    isLoading.value = true;
    try {
      // Payment release has no dedicated endpoint yet; the revenue bookings
      // feed carries the same rows.
      final data = await adminService.revenueBookings(
        query: {'sort': sortByDate.value ? 'date' : 'user'},
      );
      payments.assignAll(
        AdminBaseController._items(
          data,
        ).whereType<Map<String, dynamic>>().map(PaymentRelease.fromJson),
      );
    } on ApiException catch (error) {
      Get.log('Admin payments load failed: $error');
      showError(error);
    } finally {
      isLoading.value = false;
    }
  }

  void sortByUser() {
    if (!sortByDate.value) return;
    sortByDate.value = false;
    load();
  }

  void sortByDateSelected() {
    if (sortByDate.value) return;
    sortByDate.value = true;
    load();
  }

  void toggleExpanded(PaymentRelease payment) {
    if (!payment.canExpand) return;
    expandedId.value = expandedId.value == payment.id ? '' : payment.id;
  }
}

// ── Users ─────────────────────────────────────────────────────────────

class AdminUsersController extends AdminBaseController {
  @override
  int get tabIndex => AdminNav.users;

  final users = <User>[].obs;
  final isLoading = false.obs;
  final selectedFilter = 0.obs;

  static const filters = <String>[
    AdminStrings.filterAll,
    AdminStrings.filterPartner,
    AdminStrings.filterNormal,
  ];

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    isLoading.value = true;
    try {
      final data = await adminService.getUsers(
        query: {
          'type': switch (selectedFilter.value) {
            1 => 'partner',
            2 => 'normal',
            _ => 'all',
          },
        },
      );
      users.assignAll(
        AdminBaseController._items(
          data,
        ).whereType<Map<String, dynamic>>().map(User.fromJson),
      );
    } on ApiException catch (error) {
      Get.log('Admin users load failed: $error');
      showError(error);
    } finally {
      isLoading.value = false;
    }
  }

  void selectFilter(int index) {
    if (index == selectedFilter.value) return;
    selectedFilter.value = index;
    load();
  }

  /// Details and activate / deactivate, in a bottom sheet.
  Future<void> openUser(User user) async {
    Map<String, dynamic> detail;
    try {
      final data = await adminService.getUserDetail(user.id);
      detail = data is Map ? data.cast<String, dynamic>() : const {};
    } on ApiException catch (error) {
      showError(error);
      return;
    }

    final stats = detail['stats'] is Map
        ? (detail['stats'] as Map).cast<String, dynamic>()
        : const <String, dynamic>{};
    final active = '${detail['status'] ?? 'active'}' == 'active';

    await Get.bottomSheet<void>(
      _UserSheet(
        user: user,
        active: active,
        stats: stats,
        onToggle: () => _setStatus(user, active: !active),
        onDelete: () => _delete(user),
        onNotify: () {
          Get.back<void>();
          Get.toNamed(Routes.ADMIN_BROADCAST, arguments: user);
        },
      ),
      backgroundColor: Colors.white,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
    );
  }

  /// Permanently removes the account and its personal data. The server
  /// refuses (409) while the user has upcoming trips or live listings.
  Future<void> _delete(User user) async {
    final name = user.name.isEmpty ? user.email : user.name;
    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        title: const Text(AdminStrings.deleteUserTitle),
        content: Text(AdminStrings.deleteUserMessage(name)),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text(AdminStrings.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.danger),
            onPressed: () => Get.back(result: true),
            child: const Text(AdminStrings.deleteUser),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await adminService.deleteUser(user.id);
      Get.back(); // close the sheet
      Get.snackbar(
        AdminStrings.doneTitle,
        AdminStrings.userDeleted(name),
        duration: AdminDurations.snackbar,
        snackPosition: SnackPosition.BOTTOM,
      );
      await load();
    } on ApiException catch (error) {
      // 409: upcoming trips or live listings — the message says which.
      Get.snackbar(
        AdminStrings.cantDeleteTitle,
        error.message,
        duration: AdminDurations.snackbar,
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  Future<void> _setStatus(User user, {required bool active}) async {
    if (!active) {
      final confirmed = await Get.dialog<bool>(
        AlertDialog(
          title: const Text(AdminStrings.deactivateTitle),
          content: const Text(AdminStrings.deactivateMessage),
          actions: [
            TextButton(
              onPressed: () => Get.back(result: false),
              child: const Text(AdminStrings.cancel),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: AppTheme.danger),
              onPressed: () => Get.back(result: true),
              child: const Text(AdminStrings.deactivate),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
    }
    try {
      await adminService.setUserStatus(user.id, active ? 'active' : 'inactive');
      Get.back(); // close the sheet
      await load();
    } on ApiException catch (error) {
      showError(error);
    }
  }
}

class _UserSheet extends StatelessWidget {
  const _UserSheet({
    required this.user,
    required this.active,
    required this.stats,
    required this.onToggle,
    required this.onDelete,
    required this.onNotify,
  });

  final User user;
  final bool active;
  final Map<String, dynamic> stats;
  final VoidCallback onToggle;
  final VoidCallback onDelete;
  final VoidCallback onNotify;

  @override
  Widget build(BuildContext context) {
    String stat(String key) => '${stats[key] ?? 0}';
    final lines = <(String, String)>[
      ('Email', user.email),
      ('Phone', user.phone),
      ('Role', user.role),
      ('Status', active ? AdminStrings.userActive : AdminStrings.userInactive),
      ('Bookings', stat('totalBookings')),
      ('Upcoming', stat('upcomingBookings')),
      ('Reviews', stat('reviewsCount')),
      if (user.isPartner) ('Listings', stat('listingsTotal')),
    ];

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              user.name.isEmpty ? user.email : user.name,
              style: AdminStyle.cardTitle,
            ),
            const SizedBox(height: 12),
            for (final (label, value) in lines)
              if (value.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 90,
                        child: Text(label, style: AdminStyle.cardMeta),
                      ),
                      Expanded(child: Text(value, style: AdminStyle.cardOwner)),
                    ],
                  ),
                ),
            const SizedBox(height: 16),
            // Only active travellers and partners can be sent a notification.
            if (!user.isAdmin && active)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: onNotify,
                    icon: const Icon(Icons.campaign_outlined, size: 18),
                    label: const Text(AdminStrings.notifyUser),
                  ),
                ),
              ),
            // Admins can't deactivate themselves or each other from here.
            if (!user.isAdmin)
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: onToggle,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: active ? Colors.red : AdminPalette.green,
                  ),
                  child: Text(
                    active ? AdminStrings.deactivate : AdminStrings.activate,
                  ),
                ),
              ),
            if (!user.isAdmin)
              SizedBox(
                width: double.infinity,
                child: TextButton.icon(
                  onPressed: onDelete,
                  style: TextButton.styleFrom(foregroundColor: AppTheme.danger),
                  icon: const Icon(Icons.delete_outline, size: 18),
                  label: const Text(AdminStrings.deleteUser),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
