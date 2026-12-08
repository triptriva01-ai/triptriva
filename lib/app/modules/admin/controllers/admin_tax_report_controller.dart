import 'package:get/get.dart';

import '../../../data/models/gst.dart';
import '../../../data/providers/api_exception.dart';
import '../widgets/admin_nav.dart';
import 'admin_controller.dart';

/// Admin — the monthly GST & TCS report: TCS GSTIN-wise, and commission
/// and GST on commission partner-wise, net of cancellations in the month.
/// Opened from Partner payouts.
class AdminTaxReportController extends AdminBaseController {
  @override
  int get tabIndex => AdminNav.payment;

  /// The first day of the month shown.
  final month = DateTime(DateTime.now().year, DateTime.now().month).obs;
  final report = Rxn<TaxReport>();
  final isLoading = false.obs;

  String get monthKey =>
      '${month.value.year}-${month.value.month.toString().padLeft(2, '0')}';

  bool get isCurrentMonth {
    final now = DateTime.now();
    return month.value.year == now.year && month.value.month == now.month;
  }

  @override
  void onInit() {
    super.onInit();
    load();
  }

  void previousMonth() {
    month.value = DateTime(month.value.year, month.value.month - 1);
    load();
  }

  void nextMonth() {
    if (isCurrentMonth) return;
    month.value = DateTime(month.value.year, month.value.month + 1);
    load();
  }

  Future<void> load() async {
    final wanted = monthKey;
    isLoading.value = true;
    errorMessage.value = '';
    try {
      final data = await adminService.getTaxReport(wanted);
      // A newer month was picked while this one loaded.
      if (wanted != monthKey) return;
      report.value = data is Map
          ? TaxReport.fromJson(data.cast<String, dynamic>())
          : null;
    } on ApiException catch (error) {
      report.value = null;
      showError(error);
    } finally {
      if (wanted == monthKey) isLoading.value = false;
    }
  }
}
