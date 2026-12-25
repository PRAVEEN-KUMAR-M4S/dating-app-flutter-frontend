import 'package:get/get.dart';

import '../../auth/controller/session_controller.dart';
import '../controller/matches_controller.dart';
import '../repository/match_repository.dart';

/// Matches controller binding. Registered by HomeBinding.
class MatchesBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<MatchesController>(
      () => MatchesController(
        Get.find<MatchRepository>(),
        Get.find<SessionController>(),
      ),
    );
  }
}
