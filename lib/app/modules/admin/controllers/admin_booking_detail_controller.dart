import 'package:get/get.dart';

import '../../../data/models/admin_booking_detail.dart';
import '../../../data/models/admin_models.dart';
import '../../../data/providers/api_exception.dart';
import '../../../routes/app_pages.dart';
import '../widgets/admin_nav.dart';
import 'admin_controller.dart';

/// Admin — one booking from the Revenue list, in full. Opened with the
/// [AdminBooking] row (or its id) as the route argument.
class AdminBookingDetailController extends AdminBaseController {
  @override
  int get tabIndex => AdminNav.revenue;

  final booking = Rxn<AdminBookingDetail>();
  final isLoading = false.obs;

  /// The row tapped on the Revenue list: shown in the header while the
  /// full booking loads.
  AdminBooking? preview;
  late final String bookingId;

  @override
  void onInit() {
    super.onInit();
    final argument = Get.arguments;
    preview = argument is AdminBooking ? argument : null;
    bookingId = preview?.id ?? (argument is String ? argument : '');
    load();
  }

  Future<void> load() async {
    if (bookingId.isEmpty) {
      errorMessage.value = 'This booking could not be found.';
      return;
    }
    isLoading.value = true;
    errorMessage.value = '';
    try {
      final data = await adminService.getBooking(bookingId);
      if (data is Map) {
        booking.value = AdminBookingDetail.fromJson(data.cast());
      }
    } on ApiException catch (error) {
      showError(error);
    } finally {
      isLoading.value = false;
    }
  }

  /// The partner's full statement, where their payouts are settled.
  void openPartnerStatement() {
    final partner = booking.value?.partner;
    if (partner == null || partner.id.isEmpty) return;
    Get.toNamed(
      Routes.ADMIN_PARTNER_STATEMENT,
      arguments: {'partnerId': partner.id, 'title': partner.name},
    );
  }

  /// Refunds owed to guests, where a stuck refund is paid out.
  void openRefunds() => Get.toNamed(Routes.ADMIN_REFUNDS);

  /// Back to the Revenue list rather than switching tabs underneath it.
  @override
  void onTabSelected(int index) {
    if (index == currentTab.value) {
      Get.back();
      return;
    }
    super.onTabSelected(index);
  }
}
