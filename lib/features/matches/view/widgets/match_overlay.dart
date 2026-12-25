import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/profile_photo.dart';
import '../../../profile/model/profile_model.dart';

/// Full-screen "It's a match!" overlay with entry and heart pulse animations.
class MatchOverlay extends StatefulWidget {
  const MatchOverlay({
    super.key,
    required this.otherProfile,
    required this.myName,
    required this.myAvatarUrl,
    required this.onSendHello,
    required this.onKeepDiscovering,
  });

  final ProfileModel otherProfile;
  final String myName;
  final String myAvatarUrl;
  final VoidCallback onSendHello;
  final VoidCallback onKeepDiscovering;

  @override
  State<MatchOverlay> createState() => _MatchOverlayState();
}

class _MatchOverlayState extends State<MatchOverlay>
    with TickerProviderStateMixin {
  late final AnimationController _entrance;
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _entrance = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    )..forward();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _entrance.dispose();
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final CurvedAnimation enter = CurvedAnimation(
      parent: _entrance,
      curve: Curves.easeOutCubic,
    );
    return Material(
      color: AppColors.plum.withValues(alpha: 0.95),
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: FadeTransition(
                opacity: enter,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.coral.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Text(
                        'Kindred Match',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.coralSoft,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      "It's a match!",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        letterSpacing: -0.6,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'You and ${widget.otherProfile.firstName} '
                      'both liked each other.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 14,
                        color: Color(0xCCFFF8F3),
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 36),
                    _avatars(enter),
                    const SizedBox(height: 36),
                    AppButton(
                      label: 'Send a hello',
                      onPressed: widget.onSendHello,
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: widget.onKeepDiscovering,
                      style: TextButton.styleFrom(
                        foregroundColor: const Color(0xE6FFF8F3),
                      ),
                      child: const Text('Keep discovering'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _avatars(Animation<double> enter) {
    return SizedBox(
      height: 112,
      child: Stack(
        alignment: Alignment.center,
        children: <Widget>[
          Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              AnimatedBuilder(
                animation: enter,
                builder: (BuildContext context, Widget? child) {
                  final double t = enter.value;
                  return Opacity(
                    opacity: t.clamp(0.0, 1.0),
                    child: Transform.translate(
                      offset: Offset(-44 * (1 - t), 0),
                      child: child,
                    ),
                  );
                },
                child: ProfileAvatar(
                  imageUrl: widget.myAvatarUrl,
                  name: widget.myName,
                  size: 96,
                ),
              ),
              AnimatedBuilder(
                animation: enter,
                builder: (BuildContext context, Widget? child) {
                  final double t = enter.value;
                  return Opacity(
                    opacity: t.clamp(0.0, 1.0),
                    child: Transform.translate(
                      offset: Offset(44 * (1 - t), 0),
                      child: child,
                    ),
                  );
                },
                child: ProfileAvatar(
                  imageUrl: widget.otherProfile.avatarUrl,
                  name: widget.otherProfile.firstName,
                  size: 96,
                ),
              ),
            ],
          ),
          AnimatedBuilder(
            animation: _pulse,
            builder: (BuildContext context, Widget? child) {
              final double scale =
                  1 + 0.2 * Curves.easeInOut.transform(_pulse.value);
              return Transform.scale(scale: scale, child: child);
            },
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: AppColors.coral,
                shape: BoxShape.circle,
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.25),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: const Icon(
                Icons.favorite_rounded,
                color: Colors.white,
                size: 24,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
