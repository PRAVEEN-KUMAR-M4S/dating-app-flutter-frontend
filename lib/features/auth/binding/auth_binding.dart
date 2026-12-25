import 'package:get/get.dart';

import '../controller/auth_controller.dart';
import '../controller/session_controller.dart';
import '../repository/auth_repository.dart';

/// Keeps one AuthController for the auth flow (login, register, complete signup).
class AuthBinding extends Bindings {
  @override
  void dependencies() {
    if (!Get.isRegistered<AuthController>()) {
      Get.put<AuthController>(
        AuthController(
          Get.find<AuthRepository>(),
          Get.find<SessionController>(),
        ),
        permanent: true,
      );
    }
  }
}
