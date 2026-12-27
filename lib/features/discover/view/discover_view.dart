import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/state/screen_status.dart';
import '../../../core/state/ui_message.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/layout.dart';
import '../../../core/widgets/skeleton.dart';
import '../../../core/widgets/state_views.dart';
import '../../profile/model/profile_model.dart';
import '../controller/discover_controller.dart';
import 'widgets/profile_card.dart';

/// Screen 4: Discover deck with Accept/Decline buttons and swipe.
class DiscoverView extends StatefulWidget {
  const DiscoverView({super.key});

  @override
  State<DiscoverView> createState() => _DiscoverViewState();
}

class _DiscoverViewState extends State<DiscoverView>
    with SingleTickerProviderStateMixin {
  static const double _swipeThreshold = 95;

  late final DiscoverController _controller;
  late final AnimationController _slide;
  late final Worker _messageWorker;

  Tween<double> _slideTween = Tween<double>(begin: 0, end: 0);
  double _dragX = 0;
  bool _animatingOut = false;
  ProfileModel? _exiting;

  @override
  void initState() {
    super.initState();
    _controller = Get.find<DiscoverController>();
    _messageWorker = ever<UiMessage?>(_controller.message, _showMessage);
    _slide = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
    )..addListener(_onSlideTick);
  }

  @override
  void dispose() {
    _messageWorker.dispose();
    _slide.dispose();
    super.dispose();
  }

  void _onSlideTick() {
    if (!mounted) return;
    setState(() => _dragX = _slideTween.transform(_slide.value));
  }

  void _showMessage(UiMessage? message) {
    if (message == null || !mounted) return;
    final ScaffoldMessengerState? messenger = ScaffoldMessenger.maybeOf(
      context,
    );
    if (messenger == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message.text)));
  }

  bool get _canInteract =>
      !_animatingOut && _exiting == null && _controller.deck.isNotEmpty;

  void _onDragStart(DragStartDetails details) {
    if (!_canInteract) return;
    _slide.stop();
  }

  void _onDragUpdate(DragUpdateDetails details) {
    if (!_canInteract) return;
    setState(() => _dragX += details.delta.dx);
  }

  void _onDragEnd(DragEndDetails details) {
    if (!_canInteract) return;
    if (_dragX > _swipeThreshold) {
      _commit(Decision.accept);
    } else if (_dragX < -_swipeThreshold) {
      _commit(Decision.decline);
    } else {
      _animateDragTo(
        0,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutBack,
      );
    }
  }

  Future<void> _animateDragTo(
    double target, {
    required Duration duration,
    Curve curve = Curves.easeOut,
  }) async {
    _slideTween = Tween<double>(begin: _dragX, end: target);
    _slide.duration = duration;
    _slide.reset();
    await _slide.forward();
  }

  Future<void> _commit(Decision decision) async {
    if (_animatingOut || _exiting != null || _controller.deck.isEmpty) {
      return;
    }
    final ProfileModel card = _controller.deck.first;
    final double flyOut = MediaQuery.sizeOf(context).width + 220;
    setState(() {
      _animatingOut = true;
      _exiting = card;
    });
    // Start the save at once. The controller removes the card from the deck now,
    // so the next card is ready when the fly-out ends.
    final Future<void> decisionFuture = _controller.decide(decision);
    await _animateDragTo(
      decision == Decision.accept ? flyOut : -flyOut,
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOut,
    );
    if (!mounted) return;
    setState(() {
      _dragX = 0;
      _exiting = null;
      _animatingOut = false;
    });
    await decisionFuture;
  }

  @override
  Widget build(BuildContext context) {
    final double side = contentSidePadding(context);
    return Obx(() {
      final ScreenStatus status = _controller.status.value;
      if (status == ScreenStatus.loading) return _loading(side);
      if (status == ScreenStatus.error) {
        return ErrorStateView(
          message: _controller.errorMessage.value,
          onRetry: _controller.loadCandidates,
        );
      }
      if (status == ScreenStatus.empty && _exiting == null) {
        return EmptyStateView(
          icon: Icons.schedule_rounded,
          title: 'No more profiles',
          message: "You've seen everyone nearby for now. Check back soon.",
          actionLabel: 'Reload profiles',
          onAction: _controller.loadCandidates,
        );
      }

      final List<ProfileModel> deck = _controller.deck;
      final ProfileModel? top = deck.isNotEmpty ? deck.first : null;
      final ProfileModel? next = deck.length > 1 ? deck[1] : null;
      final ProfileModel? third = deck.length > 2 ? deck[2] : null;
      final ProfileModel? exiting = _exiting;
      if (top == null && exiting == null) return const SizedBox.shrink();
      final double dragProgress = (_dragX.abs() / 110).clamp(0.0, 1.0);
      final double progress = exiting != null ? 1.0 : dragProgress;
      final double topX = exiting == null ? _dragX : 0;

      return Padding(
        padding: EdgeInsets.fromLTRB(side, 16, side, 8),
        child: Column(
          children: <Widget>[
            Row(
              children: <Widget>[
                Text(
                  'Discover',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: AppColors.borderWarm),
                  ),
                  child: Text(
                    '${deck.length} nearby',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.plumMuted,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                clipBehavior: Clip.none,
                children: <Widget>[
                  if (third != null)
                    _stackedCard(
                      profile: third,
                      progress: progress,
                      isThird: true,
                    ),
                  if (next != null)
                    _stackedCard(
                      profile: next,
                      progress: progress,
                      isThird: false,
                    ),
                  if (top != null)
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onHorizontalDragStart: _onDragStart,
                      onHorizontalDragUpdate: _onDragUpdate,
                      onHorizontalDragEnd: _onDragEnd,
                      child: Transform.translate(
                        offset: Offset(topX, 0),
                        child: Transform.rotate(
                          angle: topX * 0.05 * math.pi / 180,
                          child: ProfileCard(
                            profile: top,
                            acceptProgress: topX > 0 ? progress : 0,
                            declineProgress: topX < 0 ? progress : 0,
                          ),
                        ),
                      ),
                    ),
                  if (exiting != null)
                    IgnorePointer(
                      child: Transform.translate(
                        offset: Offset(_dragX, 0),
                        child: Transform.rotate(
                          angle: _dragX * 0.05 * math.pi / 180,
                          child: ProfileCard(
                            profile: exiting,
                            acceptProgress: _dragX > 0 ? dragProgress : 0,
                            declineProgress: _dragX < 0 ? dragProgress : 0,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            _ActionButtons(
              enabled: !_animatingOut && exiting == null && top != null,
              onDecline: () => _commit(Decision.decline),
              onAccept: () => _commit(Decision.accept),
            ),
          ],
        ),
      );
    });
  }

  Widget _stackedCard({
    required ProfileModel profile,
    required double progress,
    required bool isThird,
  }) {
    final double scale = isThird
        ? 0.88 + 0.06 * progress
        : 0.94 + 0.06 * progress;
    final double dx = isThird ? 14 - 24 * progress : -10 + 10 * progress;
    final double dy = isThird ? 20 - 10 * progress : 10 - 10 * progress;
    final double rotation =
        (isThird ? 4.5 - 8 * progress : -3.5 + 3.5 * progress) * math.pi / 180;
    final double opacity = isThird
        ? 0.72 + 0.18 * progress
        : 0.9 + 0.1 * progress;

    return IgnorePointer(
      child: Opacity(
        opacity: opacity,
        child: Transform.translate(
          offset: Offset(dx, dy),
          child: Transform.rotate(
            angle: rotation,
            child: Transform.scale(
              scale: scale,
              child: ProfileCard(profile: profile, dim: isThird ? 0.15 : 0.05),
            ),
          ),
        ),
      ),
    );
  }

  Widget _loading(double side) {
    return Padding(
      padding: EdgeInsets.fromLTRB(side, 16, side, 8),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SkeletonBox(width: 150, height: 30, radius: 12),
          SizedBox(height: 14),
          Expanded(child: SkeletonBox(radius: 24)),
          SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              SkeletonBox(width: 64, height: 64, radius: 32),
              SizedBox(width: 28),
              SkeletonBox(width: 64, height: 64, radius: 32),
            ],
          ),
        ],
      ),
    );
  }
}

class _ActionButtons extends StatelessWidget {
  const _ActionButtons({
    required this.enabled,
    required this.onDecline,
    required this.onAccept,
  });

  final bool enabled;
  final VoidCallback onDecline;
  final VoidCallback onAccept;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        _RoundButton(
          icon: Icons.close_rounded,
          tooltip: 'Decline',
          background: Colors.white,
          foreground: AppColors.coralDark,
          border: AppColors.borderWarm,
          enabled: enabled,
          onTap: onDecline,
        ),
        const SizedBox(width: 28),
        _RoundButton(
          icon: Icons.favorite_rounded,
          tooltip: 'Accept',
          background: AppColors.coral,
          foreground: Colors.white,
          border: AppColors.coral,
          enabled: enabled,
          onTap: onAccept,
        ),
      ],
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.icon,
    required this.tooltip,
    required this.background,
    required this.foreground,
    required this.border,
    required this.enabled,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final Color background;
  final Color foreground;
  final Color border;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: enabled ? 1 : 0.5,
      child: Tooltip(
        message: tooltip,
        child: Material(
          color: background,
          elevation: 3,
          shadowColor: AppColors.plum.withValues(alpha: 0.18),
          shape: CircleBorder(side: BorderSide(color: border)),
          child: InkWell(
            onTap: enabled ? onTap : null,
            customBorder: const CircleBorder(),
            child: SizedBox(
              width: 64,
              height: 64,
              child: Icon(icon, color: foreground, size: 28),
            ),
          ),
        ),
      ),
    );
  }
}
