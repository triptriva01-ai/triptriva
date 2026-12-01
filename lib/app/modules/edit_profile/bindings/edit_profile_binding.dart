import 'package:get/get.dart';

import '../controllers/edit_profile_controller.dart';

class EditProfileBinding extends Bindings {
  EditProfileBinding({this.completing = false});

  /// The required first-sign-in step rather than the optional editor.
  final bool completing;

  @override
  void dependencies() {
    Get.lazyPut<EditProfileController>(
      () => EditProfileController(completing: completing),
    );
  }
}
