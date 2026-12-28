import 'dart:math' as math;

import 'package:flutter/gestures.dart';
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
///
/// One ValueNotifier (`_offset`) holds the top card's horizontal position.
/// The cards behind it follow the same value, so a drag or a fly-out only
/// rebuilds the cards, not the whole screen.
class DiscoverView extends StatefulWidget {
  const DiscoverView({super.key});

  @override
  State<DiscoverView> createState() => _DiscoverViewState();
}

class _DiscoverViewState extends State<DiscoverView>
    with SingleTickerProviderStateMixin {
  static const double _swipeThreshold = 95;
  static const double _stampDistance = 110;
  static const Duration _flyOutDuration = Duration(milliseconds: 260);
  static const Duration _snapBackDuration = Duration(milliseconds: 260);

  late final DiscoverController _controller;
  late final AnimationController _slide;
  late final Worker _messageWorker;

  /// Horizontal offset of the card on top (px).
  final ValueNotifier<double> _offset = ValueNotifier<double>(0);

  Tween<double> _offsetTween = Tween<double>(begin: 0, end: 0);

  double _dragX = 0;
  bool _animatingOut = false;
  ProfileModel? _exiting;

  @override
  void initState() {
    super.initState();
    _controller = Get.find<DiscoverController>();
    _messageWorker = ever<UiMessage?>(_controller.message, _showMessage);
    _slide = AnimationController(vsync: this, duration: _flyOutDuration)
      ..addListener(_onSlideTick);
  }

  @override
  void dispose() {
    _messageWorker.dispose();
    _slide.dispose();
    _offset.dispose();
    super.dispose();
  }

  void _onSlideTick() {
    final double x = _offsetTween.transform(_slide.value);
    _dragX = x;
    _offset.value = x;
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
    _dragX += details.delta.dx;
    _offset.value = _dragX;
  }

  void _onDragEnd(DragEndDetails details) {
    if (!_canInteract) return;
    if (_dragX > _swipeThreshold) {
      _commit(Decision.accept);
    } else if (_dragX < -_swipeThreshold) {
      _commit(Decision.decline);
    } else {
      _animateTo(offset: 0, duration: _snapBackDuration, curve: Curves.easeOutCubic);
    }
  }

  Future<void> _animateTo({
    required double offset,
    required Duration duration,
    required Curve curve,
  }) async {
    _offsetTween = Tween<double>(begin: _offset.value, end: offset);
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
    // so the next card is ready behind the flying card.
    final Future<void> decisionFuture = _controller.decide(decision);
    await _animateTo(
      offset: decision == Decision.accept ? flyOut : -flyOut,
      duration: _flyOutDuration,
      curve: Curves.easeOutCubic,
    );
    if (!mounted) return;
    // The next card has reached the top spot, so it takes over at offset 0
    // with no jump.
    _dragX = 0;
    _offset.value = 0;
    setState(() {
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
                      key: ValueKey<String>('third-${third.id}'),
                      profile: third,
                      isThird: true,
                    ),
                  if (next != null)
                    _stackedCard(
                      key: ValueKey<String>('next-${next.id}'),
                      profile: next,
                      isThird: false,
                    ),
                  if (top != null)
                    exiting == null
                        ? _topCard(top)
                        : RepaintBoundary(child: ProfileCard(profile: top)),
                  if (exiting != null) _exitingCard(exiting),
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

  /// The draggable top card. Follows [_offset] only.
  Widget _topCard(ProfileModel profile) {
    return ValueListenableBuilder<double>(
      valueListenable: _offset,
      builder: (BuildContext context, double x, Widget? _) {
        final double progress = (x.abs() / _stampDistance).clamp(0.0, 1.0);
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          dragStartBehavior: DragStartBehavior.down,
          onHorizontalDragStart: _onDragStart,
          onHorizontalDragUpdate: _onDragUpdate,
          onHorizontalDragEnd: _onDragEnd,
          child: Transform.translate(
            offset: Offset(x, 0),
            child: Transform.rotate(
              angle: x * 0.05 * math.pi / 180,
              child: RepaintBoundary(
                child: ProfileCard(
                  profile: profile,
                  acceptProgress: x > 0 ? progress : 0,
                  declineProgress: x < 0 ? progress : 0,
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  /// The card that flies out after a swipe or a button tap.
  Widget _exitingCard(ProfileModel profile) {
    return ValueListenableBuilder<double>(
      valueListenable: _offset,
      builder: (BuildContext context, double x, Widget? _) {
        final double progress = (x.abs() / _stampDistance).clamp(0.0, 1.0);
        return IgnorePointer(
          child: Transform.translate(
            offset: Offset(x, 0),
            child: Transform.rotate(
              angle: x * 0.05 * math.pi / 180,
              child: RepaintBoundary(
                child: ProfileCard(
                  profile: profile,
                  acceptProgress: x > 0 ? progress : 0,
                  declineProgress: x < 0 ? progress : 0,
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _stackedCard({
    required Key key,
    required ProfileModel profile,
    required bool isThird,
  }) {
    return ValueListenableBuilder<double>(
      key: key,
      valueListenable: _offset,
      child: RepaintBoundary(
        child: ProfileCard(profile: profile, dim: isThird ? 0.15 : 0.05),
      ),
      builder: (BuildContext context, double x, Widget? child) {
        final double progress = (x.abs() / _stampDistance).clamp(0.0, 1.0);
        final double scale = isThird
            ? 0.88 + 0.06 * progress
            : 0.94 + 0.06 * progress;
        final double dx = isThird ? 14 - 24 * progress : -10 + 10 * progress;
        final double dy = isThird ? 20 - 10 * progress : 10 - 10 * progress;
        final double rotation =
            (isThird ? 4.5 - 8 * progress : -3.5 + 3.5 * progress) *
            math.pi /
            180;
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
                child: Transform.scale(scale: scale, child: child),
              ),
            ),
          ),
        );
      },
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
