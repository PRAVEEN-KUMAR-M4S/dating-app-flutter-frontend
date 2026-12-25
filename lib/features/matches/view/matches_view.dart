import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/state/screen_status.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/layout.dart';
import '../../../core/widgets/skeleton.dart';
import '../../../core/widgets/state_views.dart';
import '../controller/matches_controller.dart';
import '../model/match_model.dart';
import 'widgets/match_tile.dart';

/// Screen 5: My Matches.
class MatchesView extends StatelessWidget {
  const MatchesView({super.key});

  @override
  Widget build(BuildContext context) {
    final MatchesController controller = Get.find<MatchesController>();
    final double side = contentSidePadding(context);
    return Obx(() {
      final ScreenStatus status = controller.status.value;
      if (status == ScreenStatus.loading) return _loading(side);
      if (status == ScreenStatus.error) {
        return ErrorStateView(
          message: controller.errorMessage.value,
          onRetry: controller.reloadMatches,
        );
      }
      final List<MatchModel> matches = controller.matches;
      if (status == ScreenStatus.empty || matches.isEmpty) {
        return const EmptyStateView(
          icon: Icons.favorite_border_rounded,
          title: 'No matches yet',
          message: 'Keep swiping in Discover to find your next connection.',
        );
      }
      return Padding(
        padding: EdgeInsets.fromLTRB(side, 16, side, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Text(
                  'My Matches',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(width: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.coralSoft,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '${matches.length}',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: AppColors.coralDark,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.only(bottom: 24),
                itemCount: matches.length,
                separatorBuilder: (BuildContext context, int index) =>
                    const SizedBox(height: 12),
                itemBuilder: (BuildContext context, int index) {
                  final MatchModel match = matches[index];
                  return MatchTile(
                    key: ValueKey<String>(match.id),
                    match: match,
                    index: index,
                  );
                },
              ),
            ),
          ],
        ),
      );
    });
  }

  Widget _loading(double side) {
    return Padding(
      padding: EdgeInsets.fromLTRB(side, 16, side, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const SkeletonBox(width: 170, height: 30, radius: 12),
          const SizedBox(height: 18),
          Expanded(
            child: ListView.separated(
              physics: const NeverScrollableScrollPhysics(),
              itemCount: 4,
              separatorBuilder: (BuildContext context, int index) =>
                  const SizedBox(height: 12),
              itemBuilder: (BuildContext context, int index) {
                return Container(
                  height: 84,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.borderWarm),
                  ),
                  child: const Row(
                    children: <Widget>[
                      SkeletonBox(width: 56, height: 56, radius: 16),
                      SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            SkeletonBox(width: 120, height: 16, radius: 8),
                            SizedBox(height: 8),
                            SkeletonBox(width: 70, height: 12, radius: 8),
                          ],
                        ),
                      ),
                      SkeletonBox(width: 54, height: 24, radius: 12),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
