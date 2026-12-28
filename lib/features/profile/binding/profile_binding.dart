import 'package:get/get.dart';

import '../../../core/cloudinary/cloudinary_service.dart';
import '../../auth/controller/auth_controller.dart';
import '../controller/profile_controller.dart';
import '../repository/firebase_profile_repository.dart';

/// Profile controller binding. Registered by HomeBinding.
class ProfileBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<ProfileController>(
      () => ProfileController(
        Get.find<ProfileRepository>(),
        Get.find<AuthController>(),
        Get.find<CloudinaryService>(),
      ),
    );
  }
}
