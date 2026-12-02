import 'package:core/presentation/utils/theme_utils.dart';
import 'package:flutter/material.dart';
import 'package:core/presentation/extensions/color_extension.dart';

typedef OnCupertinoActionSheetNoIconActionClick<T> = void Function(T data);

abstract class CupertinoActionSheetNoIconBuilder<T> {
  @protected
  final Key? key;
  @protected
  final String actionName;
  @protected
  OnCupertinoActionSheetNoIconActionClick<T>? onCupertinoActionSheetActionClick;

  CupertinoActionSheetNoIconBuilder(
    this.actionName,
    {
      this.key,
    }
  );

  void onActionClick(OnCupertinoActionSheetNoIconActionClick<T> onCupertinoActionSheetActionClick) {
    this.onCupertinoActionSheetActionClick = onCupertinoActionSheetActionClick;
  }

  TextStyle actionTextStyle({TextStyle? textStyle}) {
    return textStyle ??
        ThemeUtils.defaultTextStyleInterFont.copyWith(
          fontSize: 17,
          color: AppColor.primaryDarkColor,
        );
  }

  Widget build();
}