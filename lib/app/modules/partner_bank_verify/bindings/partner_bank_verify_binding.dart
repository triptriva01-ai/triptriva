import 'package:get/get.dart';

import '../controllers/partner_bank_verify_controller.dart';

class PartnerBankVerifyBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<PartnerBankVerifyController>(PartnerBankVerifyController.new);
  }
}
