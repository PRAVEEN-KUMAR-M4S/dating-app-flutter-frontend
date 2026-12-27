import 'package:firebase_auth/firebase_auth.dart';
import 'package:get/get.dart';

import '../../features/auth/controller/session_controller.dart';
import '../../features/auth/repository/auth_repository.dart';
import '../../features/auth/repository/firebase_auth_repository.dart';
import '../../features/discover/repository/discover_repository.dart';
import '../../features/discover/repository/firebase_discover_repository.dart';
import '../../features/matches/repository/firebase_match_repository.dart';
import '../../features/matches/repository/match_repository.dart';
import '../../features/profile/repository/firebase_profile_repository.dart';
import '../../features/profile/repository/profile_repository.dart';
import '../api/api_client.dart';
import '../cloudinary/cloudinary_service.dart';
import '../config/app_config.dart';

/// App-wide dependencies wired to Firebase Auth, Firestore and the Express API.
class InitialBinding extends Bindings {
  @override
  void dependencies() {
    Future<String?> idTokenProvider() async {
      final User? user = FirebaseAuth.instance.currentUser;
      if (user == null) return null;
      return user.getIdToken();
    }

    final ApiClient apiClient = ApiClient(
      baseUrl: AppConfig.apiBaseUrl,
      idTokenProvider: idTokenProvider,
    );
    Get.put<CloudinaryService>(
      CloudinaryService(
        apiBaseUrl: AppConfig.apiBaseUrl,
        idTokenProvider: idTokenProvider,
      ),
      permanent: true,
    );

    Get.put<AuthRepository>(
      FirebaseAuthRepository(apiClient: apiClient),
      permanent: true,
    );
    Get.put<ProfileRepository>(FirebaseProfileRepository(), permanent: true);
    Get.put<DiscoverRepository>(
      FirebaseDiscoverRepository(apiClient: apiClient),
      permanent: true,
    );
    Get.put<MatchRepository>(
      FirebaseMatchRepository(apiClient: apiClient),
      permanent: true,
    );

    Get.put<SessionController>(
      SessionController(
        Get.find<AuthRepository>(),
        Get.find<ProfileRepository>(),
      ),
      permanent: true,
    );
  }
}
