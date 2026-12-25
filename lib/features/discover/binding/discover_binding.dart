import 'package:get/get.dart';

import '../../auth/controller/session_controller.dart';
import '../controller/discover_controller.dart';
import '../repository/discover_repository.dart';

/// Discover controller binding. Registered by HomeBinding.
class DiscoverBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<DiscoverController>(
      () => DiscoverController(
        Get.find<DiscoverRepository>(),
        Get.find<SessionController>(),
      ),
    );
  }
}
