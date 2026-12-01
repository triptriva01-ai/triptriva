import 'package:get/get.dart';

import '../../../data/models/payout.dart';
import '../../../data/providers/api_exception.dart';
import '../widgets/admin_nav.dart';
import 'admin_controller.dart';

/// Admin — one partner's payout history: every advance, balance and
/// adjustment, paid or still owed. Opened from Partner payouts with
/// `{'partnerId', 'title'}`.
class AdminPartnerStatementController extends AdminBaseController {
  @override
  int get tabIndex => AdminNav.payment;

  late final String partnerId;
  late final String title;

  final summary = Rxn<PayoutSummary>();
  final isLoading = false.obs;

  @override
  void onInit() {
    super.onInit();
    final args = Get.arguments;
    partnerId = args is Map ? '${args['partnerId'] ?? ''}' : '';
    title = args is Map ? '${args['title'] ?? ''}' : '';
    load();
  }

  Future<void> load() async {
    if (partnerId.isEmpty) return;
    isLoading.value = true;
    errorMessage.value = '';
    try {
      final data = await adminService.getPartnerPayouts(partnerId);
      if (data is Map) {
        summary.value = PayoutSummary.fromJson(data.cast<String, dynamic>());
      }
    } on ApiException catch (error) {
      showError(error);
    } finally {
      isLoading.value = false;
    }
  }
}
