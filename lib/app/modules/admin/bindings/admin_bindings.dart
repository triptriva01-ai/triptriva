import 'package:get/get.dart';

import '../controllers/admin_controller.dart';
import '../../listing_detail/controllers/listing_detail_controller.dart';
import '../controllers/admin_partner_applications_controller.dart';
import '../controllers/admin_support_controller.dart';
import '../controllers/admin_broadcast_controller.dart';
import '../controllers/admin_refunds_controller.dart';
import '../controllers/admin_partner_statement_controller.dart';
import '../controllers/admin_tax_report_controller.dart';
import '../controllers/admin_booking_detail_controller.dart';
import '../controllers/admin_payouts_controller.dart';
import '../controllers/admin_profile_controller.dart';

class AdminRevenueBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<AdminRevenueController>(AdminRevenueController.new);
  }
}

class AdminActivitiesBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<AdminActivitiesController>(AdminActivitiesController.new);
  }
}

class AdminPaymentsBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<AdminPaymentsController>(AdminPaymentsController.new);
  }
}

class AdminUsersBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<AdminUsersController>(AdminUsersController.new);
  }
}

/// Reuses the product page's controller; the submission's id is the
/// listing's id.
class AdminActivityReviewBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<ListingDetailController>(ListingDetailController.new);
  }
}

class AdminPartnerApplicationsBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<AdminPartnerApplicationsController>(
      AdminPartnerApplicationsController.new,
    );
  }
}

class AdminPayoutsBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<AdminPayoutsController>(AdminPayoutsController.new);
  }
}

class AdminProfileBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<AdminProfileController>(AdminProfileController.new);
  }
}

class AdminSupportBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<AdminSupportController>(AdminSupportController.new);
  }
}

class AdminBroadcastBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<AdminBroadcastController>(AdminBroadcastController.new);
  }
}

class AdminRefundsBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<AdminRefundsController>(AdminRefundsController.new);
  }
}

class AdminBookingDetailBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<AdminBookingDetailController>(AdminBookingDetailController.new);
  }
}

class AdminTaxReportBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<AdminTaxReportController>(AdminTaxReportController.new);
  }
}

class AdminPartnerStatementBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<AdminPartnerStatementController>(
      AdminPartnerStatementController.new,
    );
  }
}
