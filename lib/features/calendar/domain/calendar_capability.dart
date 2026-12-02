import 'package:jmap_dart_client/jmap/core/capability/capability_identifier.dart';
import 'package:jmap_dart_client/jmap/core/session/session.dart';
import 'package:tmail_ui_user/features/base/fannana_api_capability.dart';

/// Fannana: Mailflare tells the app's device key where Calendar is
/// (`net:fannana:params:jmap:calendar` with `apiUrl`). Other servers do not
/// list it, and the app shows no Calendar.
class CalendarCapability {
  CalendarCapability._();

  static final CapabilityIdentifier identifier =
      CapabilityIdentifier(Uri.parse('net:fannana:params:jmap:calendar'));

  /// The Calendar API URL, or null when the server offers no Calendar.
  static String? apiUrl(Session? session) => FannanaApiCapability.apiUrl(session, identifier);
}
