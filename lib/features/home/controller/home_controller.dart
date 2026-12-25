import 'package:get/get.dart';

/// Bottom navigation tab indexes.
class HomeTabs {
  HomeTabs._();

  static const int discover = 0;
  static const int matches = 1;
  static const int profile = 2;
  static const int count = 3;
}

/// Controller for the bottom navigation shell.
class HomeController extends GetxController {
  final RxInt tabIndex = HomeTabs.discover.obs;

  @override
  void onInit() {
    super.onInit();
    tabIndex.value = _initialTab();
  }

  int _initialTab() {
    final dynamic args = Get.arguments;
    if (args is Map && args['tab'] is int) {
      final int tab = args['tab'] as int;
      if (tab >= 0 && tab < HomeTabs.count) return tab;
    }
    final int? fromQuery = int.tryParse(Get.parameters['tab'] ?? '');
    if (fromQuery != null && fromQuery >= 0 && fromQuery < HomeTabs.count) {
      return fromQuery;
    }
    return HomeTabs.discover;
  }

  void selectTab(int index) {
    if (index < 0 || index >= HomeTabs.count) return;
    if (index == tabIndex.value) return;
    tabIndex.value = index;
  }
}
