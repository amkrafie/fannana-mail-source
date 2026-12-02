
import 'package:core/presentation/utils/theme_utils.dart';
import 'package:flutter/material.dart';
import 'package:core/presentation/extensions/color_extension.dart';

class ItemMenuFontSizeWidgetStyle {
  static TextStyle labelTextStyle = ThemeUtils.defaultTextStyleInterFont.copyWith(
    fontSize: 16,
    fontWeight: FontWeight.w500,
    color: AppColor.primaryDarkColor,
  );

  static const EdgeInsetsGeometry selectIconPadding = EdgeInsetsDirectional.only(start: 12);
}