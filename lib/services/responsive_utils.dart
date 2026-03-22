import 'package:flutter/material.dart';

class ResponsiveUtils {
  static double getResponsiveBorderRadius(
    BuildContext context, {
    double? mobile,
    double? tablet,
    double? desktop,
  }) {
    if (isDesktop(context)) return desktop ?? 20;
    if (isTablet(context)) return tablet ?? 16;
    return mobile ?? 12;
  }

  static double getResponsiveButtonHeight(BuildContext context) {
    if (isDesktop(context)) return 60;
    if (isTablet(context)) return 56;
    return 52;
  }

  static double getResponsiveCardWidth(BuildContext context) {
    double width = getScreenWidth(context);
    if (width >= 1200) {
      return (width - (width * 0.2) - 48) / 3; // 3 cards with padding
    }
    if (width >= 600) return (width - 48) / 2; // 2 cards
    return width - 32; // 1 card
  }

  static double getResponsiveFontSize(BuildContext context, double baseSize) {
    double screenWidth = getScreenWidth(context);
    if (screenWidth >= 1200) return baseSize * 1.3;
    if (screenWidth >= 600) return baseSize * 1.15;
    return baseSize;
  }

  static double getResponsiveHeight(BuildContext context, double percentage) {
    return getScreenHeight(context) * (percentage / 100);
  }

  static double getResponsiveIconSize(BuildContext context, double baseSize) {
    if (isDesktop(context)) return baseSize * 1.4;
    if (isTablet(context)) return baseSize * 1.2;
    return baseSize;
  }

  static EdgeInsets getResponsivePadding(
    BuildContext context, {
    double? mobile,
    double? tablet,
    double? desktop,
  }) {
    double width = getScreenWidth(context);
    if (width >= 1200) {
      return EdgeInsets.all(desktop ?? 32);
    }
    if (width >= 600) {
      return EdgeInsets.all(tablet ?? 24);
    }
    return EdgeInsets.all(mobile ?? 16);
  }

  static double getResponsiveSpacing(BuildContext context, double baseSize) {
    if (isDesktop(context)) return baseSize * 1.5;
    if (isTablet(context)) return baseSize * 1.25;
    return baseSize;
  }

  static double getResponsiveWidth(BuildContext context, double percentage) {
    return getScreenWidth(context) * (percentage / 100);
  }

  static double getScreenHeight(BuildContext context) =>
      MediaQuery.of(context).size.height;

  static double getScreenWidth(BuildContext context) =>
      MediaQuery.of(context).size.width;

  static bool isDesktop(BuildContext context) =>
      MediaQuery.of(context).size.width >= 1200;

  static bool isMobile(BuildContext context) =>
      MediaQuery.of(context).size.width < 600;

  static bool isTablet(BuildContext context) =>
      MediaQuery.of(context).size.width >= 600 &&
      MediaQuery.of(context).size.width < 1200;
}
