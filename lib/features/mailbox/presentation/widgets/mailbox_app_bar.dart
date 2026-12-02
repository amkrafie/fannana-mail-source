import 'package:core/presentation/extensions/string_extension.dart';
import 'package:core/presentation/resources/image_paths.dart';
import 'package:flutter/material.dart';
import 'package:tmail_ui_user/features/base/model/ui_keys.dart';
import 'package:tmail_ui_user/features/base/widget/application_logo_with_text_widget.dart';
import 'package:tmail_ui_user/features/base/widget/user_avatar_builder.dart';
import 'package:tmail_ui_user/features/mailbox/presentation/widgets/app_grid/app_grid_icon.dart';
import 'package:tmail_ui_user/features/mailbox/presentation/widgets/support/contact_support_icon.dart';
import 'package:tmail_ui_user/main/localizations/app_localizations.dart';

typedef OnOpenSettingsAction = void Function();
typedef OnOpenAppGridAction = void Function();
typedef OnOpenContactSupportAction = void Function();
/// Fannana: opens Drive when the server offers it.
typedef OnOpenDriveAction = void Function(BuildContext context);
/// Fannana: opens Calendar when the server offers it.
typedef OnOpenCalendarAction = void Function(BuildContext context);

class MailboxAppBar extends StatelessWidget {
  final ImagePaths imagePaths;
  final String username;
  final OnOpenSettingsAction? openSettingsAction;
  final OnOpenAppGridAction? openAppGridAction;
  final OnOpenContactSupportAction? openContactSupportAction;
  final OnOpenDriveAction? openDriveAction;
  final OnOpenCalendarAction? openCalendarAction;

  const MailboxAppBar({
    super.key,
    required this.imagePaths,
    required this.username,
    this.openSettingsAction,
    this.openAppGridAction,
    this.openContactSupportAction,
    this.openDriveAction,
    this.openCalendarAction,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: 16,
        vertical: 4,
      ),
      height: 50,
      child: Row(
        children: [
          Flexible(child: ApplicationLogoWidthTextWidget(iconSize: 22)),
          const Spacer(),
          if (openCalendarAction != null)
            IconButton(
              key: const ValueKey('fannana_open_calendar_button'),
              tooltip: AppLocalizations.of(context).calendar,
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.calendar_month_outlined),
              onPressed: () => openCalendarAction!(context),
            ),
          if (openDriveAction != null)
            IconButton(
              key: const ValueKey('fannana_open_drive_button'),
              tooltip: AppLocalizations.of(context).drive,
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.folder_open_outlined),
              onPressed: () => openDriveAction!(context),
            ),
          if (openContactSupportAction != null)
            ContactSupportIcon(
              icon: imagePaths.icHelp,
              onTapAction: openContactSupportAction!,
            ),
          if (openAppGridAction != null)
            AppGridIcon(
              key: const ValueKey(UiKeys.toggleAppGridButton),
              icon: imagePaths.icAppDashboard,
              onTapAction: openAppGridAction!,
            ),
          if (openSettingsAction != null)
            UserAvatarBuilder(
              key: const ValueKey(UiKeys.userAvatar),
              username: username.firstLetterToUpperCase,
              padding: const EdgeInsetsDirectional.only(start: 4),
              onTapAction: openSettingsAction,
            ),
        ],
      ),
    );
  }
}
