import 'package:get/get.dart';

import '../controllers/partner_start_controller.dart';

class PartnerStartBinding extends Bindings {
  @override
  void dependencies() =>
      Get.lazyPut<PartnerStartController>(PartnerStartController.new);
}
