import 'package:get/get.dart';

import '../features/auth/binding/auth_binding.dart';
import '../features/auth/view/complete_signup_view.dart';
import '../features/auth/view/login_view.dart';
import '../features/auth/view/register_view.dart';
import '../features/auth/view/splash_view.dart';
import '../features/home/binding/home_binding.dart';
import '../features/home/view/home_view.dart';
import 'app_routes.dart';

/// Page table for GetMaterialApp.
abstract final class AppPages {
  static final List<GetPage<dynamic>> pages = <GetPage<dynamic>>[
    GetPage<void>(name: Routes.splash, page: () => const SplashView()),
    GetPage<void>(
      name: Routes.login,
      page: () => const LoginView(),
      binding: AuthBinding(),
    ),
    GetPage<void>(
      name: Routes.register,
      page: () => const RegisterView(),
      binding: AuthBinding(),
    ),
    GetPage<void>(
      name: Routes.completeSignup,
      page: () => const CompleteSignupView(),
      binding: AuthBinding(),
    ),
    GetPage<void>(
      name: Routes.home,
      page: () => const HomeView(),
      binding: HomeBinding(),
    ),
  ];
}
