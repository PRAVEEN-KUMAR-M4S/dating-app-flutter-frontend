import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../../discover/controller/discover_controller.dart';
import '../../discover/view/discover_view.dart';
import '../../matches/view/matches_view.dart';
import '../../matches/view/widgets/match_overlay.dart';
import '../../profile/controller/profile_controller.dart';
import '../../profile/model/profile_model.dart';
import '../../profile/view/profile_view.dart';
import '../controller/home_controller.dart';

/// Bottom navigation shell: Discover, Matches, Profile.
class HomeView extends StatelessWidget {
  const HomeView({super.key});

  @override
  Widget build(BuildContext context) {
    final HomeController home = Get.find<HomeController>();
    final DiscoverController discover = Get.find<DiscoverController>();
    final ProfileController profile = Get.find<ProfileController>();

    return Obx(() {
      final ProfileModel? matched = discover.matchedProfile.value;
      return Stack(
        children: <Widget>[
          Scaffold(
            backgroundColor: AppColors.cream,
            body: SafeArea(
              bottom: false,
              child: IndexedStack(
                index: home.tabIndex.value,
                children: const <Widget>[
                  DiscoverView(),
                  MatchesView(),
                  ProfileView(),
                ],
              ),
            ),
            bottomNavigationBar: DecoratedBox(
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(
                  top: BorderSide(color: AppColors.borderWarm),
                ),
              ),
              child: NavigationBar(
                selectedIndex: home.tabIndex.value,
                onDestinationSelected: home.selectTab,
                destinations: const <NavigationDestination>[
                  NavigationDestination(
                    icon: Icon(Icons.explore_outlined),
                    selectedIcon: Icon(Icons.explore_rounded),
                    label: 'Discover',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.favorite_border_rounded),
                    selectedIcon: Icon(Icons.favorite_rounded),
                    label: 'Matches',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.person_outline_rounded),
                    selectedIcon: Icon(Icons.person_rounded),
                    label: 'Profile',
                  ),
                ],
              ),
            ),
          ),
          if (matched != null)
            Positioned.fill(
              child: MatchOverlay(
                otherProfile: matched,
                myName: profile.displayName.value,
                myAvatarUrl: profile.avatarUrl.value,
                onSendHello: () {
                  discover.dismissMatch();
                  home.selectTab(HomeTabs.matches);
                },
                onKeepDiscovering: discover.dismissMatch,
              ),
            ),
        ],
      );
    });
  }
}
