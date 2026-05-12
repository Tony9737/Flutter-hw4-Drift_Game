import 'package:flutter/material.dart';

/// 應用程式中使用的顏色常數
class AppColors {
  AppColors._();

  // 主題色
  static const Color primary = Color(0xFF0B3D5B);
  static const Color secondary = Color(0xFF102A43);

  // UI 顏色
  static const Color road = Color(0xFF3C4048);
  static const Color edgeYellow = Color(0xFFFFD166);
  static const Color centerLine = Color.fromARGB(178, 255, 255, 255);
  static const Color nitroCyan = Color(0xFF7EE7FF);
  static const Color nitroGlow = Color(0xFF7EE7FF);
  static const Color block = Color(0xFF9AA0A6);
  static const Color carBody = Color(0xFFF5F7FA);
  static const Color carAccent = Color(0xFFFFD166);
  static const Color carWheel = Color(0xFF2B2D42);
  static const Color healthRed = Color(0xFFFF6B6B);

  // 陰影與透明色
  static Color blockShadow = Colors.black.withValues(alpha: 0.25);
  static Color nitroGlowAlpha = const Color(0xFF7EE7FF).withValues(alpha: 0.2);
  static Color hudBackground = Colors.black.withValues(alpha: 0.3);
  static Color hudBorder = Colors.white24;
  static Color tooltipBackground = Colors.black.withValues(alpha: 0.45);
  static Color gameOverOverlay = Colors.black.withValues(alpha: 0.60);
  static Color gameOverBackground = Colors.white24;
  static Color carShadow = Colors.black.withValues(alpha: 0.22);
  static Color sliderInactive = Colors.white12;
  static Color sliderOverlay = const Color(0xFFFFD166).withValues(alpha: 0.12);
}
