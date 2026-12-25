import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// Side padding that keeps content centered and readable on wide screens.
double contentSidePadding(
  BuildContext context, {
  double maxWidth = 520,
  double minPadding = 20,
}) {
  final double width = MediaQuery.sizeOf(context).width;
  return math.max(minPadding, (width - maxWidth) / 2);
}
