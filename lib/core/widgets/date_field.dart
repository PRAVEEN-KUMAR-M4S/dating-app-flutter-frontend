import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Tappable date field used for the date of birth.
class DateField extends StatelessWidget {
  const DateField({
    super.key,
    required this.label,
    required this.value,
    required this.onTap,
    this.errorText,
    this.badgeText,
    this.placeholder = 'Select your date of birth',
  });

  final String label;
  final String value;
  final VoidCallback? onTap;
  final String? errorText;
  final String? badgeText;
  final String placeholder;

  @override
  Widget build(BuildContext context) {
    final bool isEmpty = value.trim().isEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.plum,
              ),
            ),
            const Spacer(),
            if (badgeText != null)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: AppColors.coralSoft,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  badgeText!,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: AppColors.coralDark,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: InputDecorator(
            decoration: InputDecoration(
              errorText: errorText,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 15,
              ),
              suffixIcon: const Icon(
                Icons.calendar_today_outlined,
                size: 18,
                color: AppColors.plumMuted,
              ),
            ),
            child: Text(
              isEmpty ? placeholder : value,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: isEmpty ? AppColors.plumMuted : AppColors.plum,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
