import 'package:core/presentation/extensions/color_extension.dart';
import 'package:core/presentation/utils/responsive_utils.dart';
import 'package:core/presentation/utils/theme_utils.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:tmail_ui_user/features/manage_account/presentation/app_icon/app_icon_catalog.dart';
import 'package:tmail_ui_user/features/manage_account/presentation/app_icon/app_icon_controller.dart';
import 'package:tmail_ui_user/features/manage_account/presentation/menu/settings_utils.dart';
import 'package:tmail_ui_user/main/localizations/app_localizations.dart';

/// Settings → App icon (owner, 2026-10-27: «Can we add all those icons as
/// choices», with colours): the catalogue's 30 icons, one row per drawing
/// in its six colours, the one on the home screen ringed. A tap switches it.
class AppIconView extends GetWidget<AppIconController> {
  const AppIconView({super.key});

  @override
  Widget build(BuildContext context) {
    final appLocalizations = AppLocalizations.of(context);
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    final marks = <String>[];
    for (final option in appIconOptions) {
      if (!marks.contains(option.mark)) marks.add(option.mark);
    }

    return Container(
      color: SettingsUtils.getBackgroundColor(context, Get.find<ResponsiveUtils>()),
      padding: SettingsUtils.getMarginViewForSettingDetails(context, Get.find<ResponsiveUtils>()),
      // Rebuilt when the phone answers whether it can switch icons.
      child: Obx(() => ListView(
        children: [
          const SizedBox(height: 10),
          Text(
            appLocalizations.appIconSettingExplanation,
            style: ThemeUtils.defaultTextStyleInterFont.copyWith(
              fontSize: 15,
              height: 20 / 15,
              color: AppColor.colorSettingExplanation),
          ),
          if (!controller.supported.value)
            Padding(
                padding: const EdgeInsets.only(top: 20),
                child: Text(
                  appLocalizations.appIconUnsupported,
                  style: ThemeUtils.defaultTextStyleInterFont.copyWith(
                    fontSize: 15,
                    height: 20 / 15,
                    color: AppColor.colorSettingExplanation),
                ),
              ),
          if (controller.supported.value) for (final mark in marks) ...[
            const SizedBox(height: 20),
            Text(
              _name(appIconMarkNames[mark], arabic),
              style: ThemeUtils.defaultTextStyleInterFont.copyWith(
                fontSize: 17,
                height: 22 / 17,
                fontWeight: FontWeight.w500,
                color: AppColor.primaryDarkColor)),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final option in appIconOptions.where((option) => option.mark == mark))
                  _AppIconTile(option: option, label: _name(appIconColourNames[option.colour], arabic)),
              ],
            ),
          ],
          const SizedBox(height: 24),
        ],
      )),
    );
  }

  static String _name((String, String)? names, bool arabic) =>
    names == null ? '' : (arabic ? names.$1 : names.$2);
}

class _AppIconTile extends GetWidget<AppIconController> {
  final AppIconOption option;
  final String label;

  const _AppIconTile({required this.option, required this.label});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final selected = controller.currentIcon.value == option.id;
      final switching = controller.switchingTo.value == option.id;

      return Semantics(
        button: true,
        selected: selected,
        label: label,
        child: InkWell(
          key: ValueKey('app_icon_${option.id}'),
          borderRadius: BorderRadius.circular(18),
          onTap: () => controller.selectIcon(context, option.id),
          child: SizedBox(
            width: 76,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: selected ? AppColor.primaryColor : Colors.transparent,
                      width: 2.5),
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Image.asset(option.asset, width: 60, height: 60),
                      if (switching)
                        const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2.5)),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ThemeUtils.defaultTextStyleInterFont.copyWith(
                    fontSize: 13,
                    height: 18 / 13,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                    color: selected ? AppColor.primaryColor : AppColor.colorSettingExplanation),
                ),
              ],
            ),
          ),
        ),
      );
    });
  }
}
