import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:tmail_ui_user/main/localizations/app_localizations.dart';

/// Fannana: the code from the authenticator app, when the Mailflare account
/// has two-factor sign-in (MailflareDeviceSignIn). Null when she cancels.
/// The text controller is left to the garbage collector: disposing it when
/// the dialog's future completes would race the closing animation, which
/// still draws the field.
Future<String?> askSecondFactorCode(BuildContext context) {
  final controller = TextEditingController();
  final l10n = AppLocalizations.of(context);
  return showDialog<String>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) {
      void submit() {
        final code = controller.text.trim();
        if (code.length >= 6) Navigator.of(dialogContext).pop(code);
      }

      return AlertDialog(
        title: Text(l10n.twoFactorCodeTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.twoFactorCodeMessage),
            const SizedBox(height: 12),
            TextField(
              key: const Key('login_second_factor_code'),
              controller: controller,
              autofocus: true,
              keyboardType: TextInputType.visiblePassword,
              autofillHints: const [AutofillHints.oneTimeCode],
              inputFormatters: [LengthLimitingTextInputFormatter(32)],
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => submit(),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: submit,
            child: Text(l10n.signIn),
          ),
        ],
      );
    },
  );
}
