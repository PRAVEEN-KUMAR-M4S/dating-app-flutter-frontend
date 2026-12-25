import 'package:get/get.dart';

import '../../discover/binding/discover_binding.dart';
import '../../matches/binding/matches_binding.dart';
import '../../profile/binding/profile_binding.dart';
import '../controller/home_controller.dart';

/// Registers the user-specific controllers of the Home shell.
class HomeBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<HomeController>(() => HomeController());
    DiscoverBinding().dependencies();
    MatchesBinding().dependencies();
    ProfileBinding().dependencies();
  }
}
