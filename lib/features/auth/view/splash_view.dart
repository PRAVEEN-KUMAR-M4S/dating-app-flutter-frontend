import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/state/screen_status.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_button.dart';
import '../controller/session_controller.dart';

/// Launch screen. Restores the saved session and opens the right screen.
class SplashView extends StatefulWidget {
  const SplashView({super.key});

  @override
  State<SplashView> createState() => _SplashViewState();
}

class _SplashViewState extends State<SplashView> {
  late final SessionController _session;

  @override
  void initState() {
    super.initState();
    _session = Get.find<SessionController>();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _session.restore();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.cream,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: AppColors.coral,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: <BoxShadow>[
                      BoxShadow(
                        color: AppColors.plum.withValues(alpha: 0.14),
                        blurRadius: 24,
                        offset: const Offset(0, 10),
                        spreadRadius: -6,
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.favorite_rounded,
                    color: Colors.white,
                    size: 38,
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'Kindred',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 6),
                Text(
                  'Meaningful connections for adults',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 36),
                Obx(() {
                  if (_session.status.value == ScreenStatus.error) {
                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(
                          _session.errorMessage.value,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: 180,
                          child: AppButton(
                            label: 'Retry',
                            onPressed: _session.restore,
                          ),
                        ),
                      ],
                    );
                  }
                  return const SizedBox(
                    width: 28,
                    height: 28,
                    child: CircularProgressIndicator(strokeWidth: 2.6),
                  );
                }),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
