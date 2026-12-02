import 'package:core/presentation/resources/image_paths.dart';
import 'package:core/presentation/utils/app_toast.dart';
import 'package:core/utils/app_logger.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:tmail_ui_user/features/manage_account/presentation/app_icon/app_icon_catalog.dart';
import 'package:tmail_ui_user/features/manage_account/presentation/app_icon/app_icon_channel.dart';
import 'package:tmail_ui_user/main/localizations/app_localizations.dart';

/// Settings → App icon: which of the catalogue's icons is on the home
/// screen, and switching to another.
class AppIconController extends GetxController {
  final AppIconChannel _channel;

  AppIconController(this._channel);

  final imagePaths = Get.find<ImagePaths>();
  final _appToast = Get.find<AppToast>();

  /// The icon on the home screen; null until the phone has answered.
  final currentIcon = Rxn<String>();

  /// The icon being switched to, so a second tap waits for the first.
  final switchingTo = Rxn<String>();

  /// False where the phone cannot switch icons (or this build has no native
  /// side): the screen says so instead of offering icons that cannot apply.
  final supported = RxBool(true);

  @override
  Future<void> onInit() async {
    super.onInit();
    supported.value = await _channel.isSupported();
    if (!supported.value) return;
    try {
      currentIcon.value = await _channel.current();
    } catch (error) {
      logError('AppIconController::onInit(): could not read the icon', exception: error);
      currentIcon.value = defaultAppIconId;
    }
  }

  Future<void> selectIcon(BuildContext context, String id) async {
    if (id == currentIcon.value || switchingTo.value != null) return;
    switchingTo.value = id;
    try {
      final pending = await _channel.set(id);
      currentIcon.value = id;
      if (pending && context.mounted) {
        _appToast.showToastSuccessMessage(context, AppLocalizations.of(context).appIconChangesWhenYouLeave);
      }
    } catch (error) {
      logError('AppIconController::selectIcon(): could not switch to $id', exception: error);
      if (context.mounted) {
        _appToast.showToastErrorMessage(context, AppLocalizations.of(context).appIconChangeFailed);
      }
    } finally {
      switchingTo.value = null;
    }
  }
}
