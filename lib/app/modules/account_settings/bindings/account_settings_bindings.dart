import 'package:get/get.dart';

import '../controllers/account_settings_controllers.dart';
import '../controllers/data_privacy_controller.dart';

class LanguageBinding extends Bindings {
  @override
  void dependencies() =>
      Get.lazyPut<LanguageController>(LanguageController.new);
}

class CustomerSupportBinding extends Bindings {
  @override
  void dependencies() =>
      Get.lazyPut<CustomerSupportController>(CustomerSupportController.new);
}

class DataPrivacyBinding extends Bindings {
  @override
  void dependencies() => Get.lazyPut<DataPrivacyController>(
    DataPrivacyController.new,
    fenix: true,
  );
}
