import 'package:flutter/material.dart';

/// Shared visual palette and shadows used across the LookIn mobile app.
class AppTheme {
  static const Color primaryBlue = Color(0xFF1769FF);
  static const Color darkBlue = Color(0xFF2855D9);
  static const Color cyanDate = Color(0xFF00BCEB);
  static const Color textDark = Color(0xFF17191D);
  static const Color textGrey = Color(0xFF7C8798);
  static const Color textLightGrey = Color(0xFF9A9DA3);
  static const Color scaffoldBg = Color(0xFFF4F5F7);
  static const Color greenPresent = Color(0xFF176522);
  static const Color greenBadgeBg = Color(0xFFDDF5E8);
  static const Color greenBadgeText = Color(0xFF18734A);
  static const Color purpleBadgeBg = Color(0xFFF0E2FA);
  static const Color purpleBadgeText = Color(0xFF7B3FB4);
  static const Color blueBadgeBg = Color(0xFFE0EDFF);
  static const Color blueBadgeText = Color(0xFF2460D9);
  static const Color orangeBadgeBg = Color(0xFFFFE9CF);
  static const Color orangeBadgeText = Color(0xFFB05A00);
  static const Color redBadgeBg = Color(0xFFFCE8E8);
  static const Color redBadgeText = Color(0xFFB42318);
  static const Color redBorder = Color(0xFFA31D1D);

  static List<BoxShadow> cardShadow = [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.04),
      blurRadius: 10,
      offset: const Offset(0, 3),
    ),
  ];
}

typedef HrdTheme = AppTheme;
