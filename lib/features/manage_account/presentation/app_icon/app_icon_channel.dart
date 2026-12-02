import 'package:core/utils/platform_info.dart';
import 'package:flutter/services.dart';
import 'package:tmail_ui_user/features/manage_account/presentation/app_icon/app_icon_catalog.dart';

/// Whether Settings offers the app-icon picker (on a phone). The owner wants
/// it for Pro artists (2026-10-27: «Can we add all those icons as choices for
/// pro»), but Fannana's plans live on beauty.fannana.net and Mailflare has no
/// link to them, so this app cannot tell a Pro artist from anyone else: until
/// accounts are linked it is open to every mailbox. Replace this with that
/// plan check when there is one.
const bool appIconPickerEnabled = true;

/// The native side of the app-icon picker: AppIconChannel.kt on Android
/// (one launcher activity-alias per icon) and AppDelegate.swift on iOS
/// (setAlternateIconName). The icon ids travel with every call, so the
/// native code keeps no list of its own and cannot drift from the catalogue.
class AppIconChannel {
  static const _channel = MethodChannel('net.fannana.mail/app_icon');

  const AppIconChannel();

  Map<String, Object> _args([String? icon]) => {
    'icons': [for (final option in appIconOptions) option.id],
    'defaultIcon': defaultAppIconId,
    if (icon != null) 'icon': icon,
  };

  /// False on the web, and in a build whose native side has no channel.
  Future<bool> isSupported() async {
    if (!PlatformInfo.isMobile) return false;
    try {
      return await _channel.invokeMethod<bool>('supported', _args()) ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  /// The id of the icon on the home screen now.
  Future<String> current() async {
    final id = await _channel.invokeMethod<String>('get', _args());
    return appIconOptions.any((option) => option.id == id) ? id! : defaultAppIconId;
  }

  /// Puts [id] on the home screen. iOS switches at once and shows its own
  /// alert. Android keeps the choice and switches when she leaves the app
  /// (AppIconChannel.kt says why), and answers true for that.
  Future<bool> set(String id) async {
    final answer = await _channel.invokeMethod<Object?>('set', _args(id));
    return answer is Map && answer['pending'] == true;
  }
}
