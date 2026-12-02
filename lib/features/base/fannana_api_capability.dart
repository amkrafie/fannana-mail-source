import 'package:jmap_dart_client/jmap/core/capability/capability_identifier.dart';
import 'package:jmap_dart_client/jmap/core/capability/default_capability.dart';
import 'package:jmap_dart_client/jmap/core/session/session.dart';

/// Fannana: Mailflare lists the REST APIs the app's device key may use (Drive,
/// Calendar) as `net:fannana:params:jmap:*` capabilities in the JMAP session,
/// each with its `apiUrl`. Other servers list none, and the app hides them.
class FannanaApiCapability {
  FannanaApiCapability._();

  /// The API URL for [identifier], or null when the server does not offer it.
  static String? apiUrl(Session? session, CapabilityIdentifier identifier) {
    if (session == null) return null;
    final properties = session.capabilities[identifier];
    if (properties is! DefaultCapability) return null;
    final url = properties.properties?['apiUrl'];
    if (url is! String || url.isEmpty) return null;
    final uri = Uri.tryParse(url);
    if (uri == null || !(uri.isScheme('https') || uri.isScheme('http'))) return null;
    return url;
  }
}
