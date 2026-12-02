import 'package:tmail_ui_user/main/deep_links/deep_link_action_type.dart';
import 'package:tmail_ui_user/main/deep_links/deep_link_data.dart';

/// `mailflare://signin?server=…&email=…&key=…`, the link in the QR code that
/// Mailflare shows when it creates an app password (Settings → App passwords).
/// Scanning it with the camera opens the app and signs in with Basic auth.
class SignInDeepLinkData extends DeepLinkData {
  static const List<String> schemes = ['mailflare', 'fannanamail'];

  final String server;
  final String? email;
  final String appPassword;

  SignInDeepLinkData({
    required this.server,
    required this.appPassword,
    this.email,
  }) : super(actionType: DeepLinkActionType.signIn);

  static SignInDeepLinkData? fromUri(Uri uri) {
    if (!schemes.contains(uri.scheme.toLowerCase())) return null;
    final server = uri.queryParameters['server']?.trim();
    final key = uri.queryParameters['key']?.trim();
    if (server == null || server.isEmpty || key == null || key.isEmpty) {
      return null;
    }
    final serverUri = Uri.tryParse(server);
    if (serverUri == null || serverUri.scheme != 'https' || serverUri.host.isEmpty) {
      return null;
    }
    final email = uri.queryParameters['email']?.trim();
    return SignInDeepLinkData(
      server: server,
      appPassword: key,
      email: email == null || email.isEmpty ? null : email,
    );
  }

  /// The key is a credential: never print it.
  @override
  String toString() => 'SignInDeepLinkData(server: $server, email: $email)';

  @override
  List<Object?> get props => [...super.props, server, email, appPassword];
}
