import 'package:get/get.dart';

import '../controllers/partner_payouts_controller.dart';

class PartnerPayoutsBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<PartnerPayoutsController>(PartnerPayoutsController.new);
  }
}
