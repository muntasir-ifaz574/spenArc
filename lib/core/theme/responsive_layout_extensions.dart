import 'package:flutter/material.dart';

extension ResponsiveLayoutExtension on BuildContext {
  double get screenWidth => MediaQuery.of(this).size.width;
  double get screenHeight => MediaQuery.of(this).size.height;

  bool get isCompact => screenWidth < 600;

  bool get isMedium => screenWidth >= 600 && screenWidth < 960;

  bool get isExpanded => screenWidth >= 960;
}
