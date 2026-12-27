import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/profile_photo.dart';
import '../../../profile/model/profile_model.dart';

/// The Discover card: photo, first name, age, city and interests.
/// [acceptProgress] and [declineProgress] show the swipe stamps.
class ProfileCard extends StatelessWidget {
  const ProfileCard({
    super.key,
    required this.profile,
    this.acceptProgress = 0,
    this.declineProgress = 0,
    this.dim = 0,
  });

  final ProfileModel profile;
  final double acceptProgress;
  final double declineProgress;
  final double dim;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.borderWarm),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: AppColors.plum.withValues(alpha: 0.14),
            blurRadius: 32,
            offset: const Offset(0, 14),
            spreadRadius: -6,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            ColoredBox(
              color: AppColors.skeleton,
              child: ProfilePhoto(
                imageUrl: profile.avatarUrl,
                name: profile.firstName,
                textScale: 2.4,
              ),
            ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: <Color>[Color(0x003D2352), Color(0xE63D2352)],
                  stops: <double>[0.42, 1.0],
                ),
              ),
            ),
            if (acceptProgress > 0)
              Positioned(
                top: 22,
                left: 18,
                child: Opacity(
                  opacity: acceptProgress.clamp(0.0, 1.0),
                  child: const _Stamp(
                    label: 'ACCEPT',
                    color: AppColors.accept,
                    angle: -12,
                  ),
                ),
              ),
            if (declineProgress > 0)
              Positioned(
                top: 22,
                right: 18,
                child: Opacity(
                  opacity: declineProgress.clamp(0.0, 1.0),
                  child: const _Stamp(
                    label: 'DECLINE',
                    color: AppColors.coral,
                    angle: 12,
                  ),
                ),
              ),
            Positioned(
              left: 20,
              right: 20,
              bottom: 20,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    '${profile.firstName}, ${profile.age}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      letterSpacing: -0.4,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: <Widget>[
                      const Icon(
                        Icons.location_on_rounded,
                        size: 16,
                        color: Color(0xE6FFF8F3),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          profile.city,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: Color(0xE6FFF8F3),
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (profile.interests.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: profile.interests
                          .map(
                            (String interest) => Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                interest,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ],
                ],
              ),
            ),
            if (dim > 0)
              Positioned.fill(
                child: IgnorePointer(
                  child: ColoredBox(
                    color: AppColors.plum.withValues(alpha: dim),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Stamp extends StatelessWidget {
  const _Stamp({required this.label, required this.color, required this.angle});

  final String label;
  final Color color;
  final double angle;

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: angle * 3.1415926535 / 180,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.plum.withValues(alpha: 0.25),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color, width: 3),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.2,
            color: color,
          ),
        ),
      ),
    );
  }
}
