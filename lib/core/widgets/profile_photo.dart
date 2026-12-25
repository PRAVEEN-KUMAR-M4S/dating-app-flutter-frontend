import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../utils/name_utils.dart';

/// Network photo with a warm initials placeholder when the image is
/// missing, still loading, or offline.
class ProfilePhoto extends StatelessWidget {
  const ProfilePhoto({
    super.key,
    required this.imageUrl,
    required this.name,
    this.fit = BoxFit.cover,
    this.textScale = 1.0,
  });

  final String imageUrl;
  final String name;
  final BoxFit fit;
  final double textScale;

  @override
  Widget build(BuildContext context) {
    final String url = imageUrl.trim();
    if (url.isEmpty) {
      return _PhotoFallback(name: name, textScale: textScale);
    }
    return Image.network(
      url,
      fit: fit,
      width: double.infinity,
      height: double.infinity,
      loadingBuilder: (BuildContext context, Widget child, ImageChunkEvent? p) {
        if (p == null) return child;
        return _PhotoFallback(name: name, textScale: textScale);
      },
      errorBuilder: (BuildContext context, Object error, StackTrace? stack) {
        return _PhotoFallback(name: name, textScale: textScale);
      },
    );
  }
}

class _PhotoFallback extends StatelessWidget {
  const _PhotoFallback({required this.name, required this.textScale});

  final String name;
  final double textScale;

  @override
  Widget build(BuildContext context) {
    final List<Color> colors = NameUtils.gradientFor(name);
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ),
      ),
      alignment: Alignment.center,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Text(
            NameUtils.initials(name),
            style: TextStyle(
              fontSize: 34 * textScale,
              fontWeight: FontWeight.w800,
              color: AppColors.plum,
              letterSpacing: 0.5,
            ),
          ),
        ),
      ),
    );
  }
}

/// Circular avatar built on [ProfilePhoto].
class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({
    super.key,
    required this.imageUrl,
    required this.name,
    this.size = 96,
    this.borderWidth = 4,
    this.borderColor = Colors.white,
  });

  final String imageUrl;
  final String name;
  final double size;
  final double borderWidth;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: borderColor, width: borderWidth),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: AppColors.plum.withValues(alpha: 0.12),
            blurRadius: 18,
            offset: const Offset(0, 8),
            spreadRadius: -4,
          ),
        ],
      ),
      child: ClipOval(
        child: ProfilePhoto(
          imageUrl: imageUrl,
          name: name,
          textScale: size / 96,
        ),
      ),
    );
  }
}
