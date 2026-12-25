import 'package:flutter/material.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/theme/app_colors.dart';

/// Debug switches for the fake backend. Visible in debug builds only.
class DebugPanel extends StatefulWidget {
  const DebugPanel({super.key});

  @override
  State<DebugPanel> createState() => _DebugPanelState();
}

class _DebugPanelState extends State<DebugPanel> {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.borderWarm),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Row(
            children: <Widget>[
              Icon(Icons.bug_report_outlined, size: 18, color: AppColors.plum),
              SizedBox(width: 8),
              Text(
                'Debug switches',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.plum,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          const Text(
            'Fake backend only. Reload a screen to apply.',
            style: TextStyle(fontSize: 11.5, color: AppColors.plumMuted),
          ),
          const SizedBox(height: 6),
          _switchRow(
            'Force auth error',
            AppConfig.forceAuthError,
            (bool v) => AppConfig.forceAuthError = v,
          ),
          _switchRow(
            'Force profile load error',
            AppConfig.forceProfileLoadError,
            (bool v) => AppConfig.forceProfileLoadError = v,
          ),
          _switchRow(
            'Force profile save error',
            AppConfig.forceProfileSaveError,
            (bool v) => AppConfig.forceProfileSaveError = v,
          ),
          _switchRow(
            'Force discover error',
            AppConfig.forceDiscoverError,
            (bool v) => AppConfig.forceDiscoverError = v,
          ),
          _switchRow(
            'Force swipe error',
            AppConfig.forceDecideError,
            (bool v) => AppConfig.forceDecideError = v,
          ),
          _switchRow(
            'Force matches error',
            AppConfig.forceMatchesError,
            (bool v) => AppConfig.forceMatchesError = v,
          ),
          _switchRow(
            'Simulate half signup',
            AppConfig.simulateHalfSignup,
            (bool v) => AppConfig.simulateHalfSignup = v,
          ),
        ],
      ),
    );
  }

  Widget _switchRow(String label, bool value, ValueChanged<bool> onChanged) {
    return Row(
      children: <Widget>[
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: AppColors.plum,
            ),
          ),
        ),
        Switch.adaptive(
          value: value,
          activeTrackColor: AppColors.coral,
          onChanged: (bool next) => setState(() => onChanged(next)),
        ),
      ],
    );
  }
}
