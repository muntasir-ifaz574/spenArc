import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // Core Brand Colors
  static const Color scaffoldBg = Color(0xFF0F172A);
  static const Color surface = Color(0xFF1E293B);
  static const Color primary = Color(0xFF2563EB);
  static const Color secondary = Color(0xFF8B5CF6);
  static const Color accentPink = Color(0xFFEC4899);
  
  // Semantic Colors
  static const Color deposit = Color(0xFF10B981);
  static const Color warning = Color(0xFFF59E0B);
  static const Color error = Color(0xFFEF4444);
  static const Color info = Color(0xFF3B82F6);

  // Category Specific Palette
  static const Color foodBlue = Color(0xFF3B82F6);
  static const Color billsAmber = Color(0xFFF59E0B);
  static const Color entertainmentPink = Color(0xFFEC4899);
  static const Color shoppingGreen = Color(0xFF10B981);
  static const Color travelPurple = Color(0xFF8B5CF6);
  static const Color othersGrey = Color(0xFF64748B);

  // Fallback fallback background colors for shaders
  static const Color crimsonFallback = Color(0xFF3B0712);
  static const Color blueFallback = Color(0xFF0F2D54);

  // Common Utility Wrapper Constants
  static const Color white = Colors.white;
  static const Color black = Colors.black;
  static const Color transparent = Colors.transparent;
  static const Color grey = Colors.grey;

  // Material Palette Wrappers
  static final Color grey50 = Colors.grey.shade50;
  static final Color grey400 = Colors.grey.shade400;
  static final Color grey500 = Colors.grey.shade500;
  static final Color grey600 = Colors.grey.shade600;
  static final Color grey700 = Colors.grey.shade700;
  static final Color grey800 = Colors.grey.shade800;

  static final Color red50 = Colors.red.shade50;
  static final Color green50 = Colors.green.shade50;

  static const Color redAccent = Colors.redAccent;
  static const Color orangeAccent = Colors.orangeAccent;
  static const Color purpleAccent = Colors.purpleAccent;
  static const Color blueAccent = Colors.blueAccent;
  static const Color greenAccent = Colors.greenAccent;
  static const Color amberAccent = Colors.amberAccent;
}
