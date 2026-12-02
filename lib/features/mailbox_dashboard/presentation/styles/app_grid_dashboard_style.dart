import 'package:flutter/material.dart';
import 'package:core/presentation/extensions/color_extension.dart';

class AppGridDashboardStyle {
  static const double iconSize = 42;
  static const double hoverIconSize = 80;
  static const EdgeInsetsGeometry padding = EdgeInsetsDirectional.symmetric(horizontal: 10, vertical: 14);
  static final List<BoxShadow> cardShadow = [
    BoxShadow(
      color: AppColor.primaryDarkColor.withValues(alpha: 0.15),
      blurRadius: 20,
      offset: Offset.zero
    ),
  ];
}