import 'package:dio/dio.dart';

/// Fannana: signing in to Mailflare with the account password.
///
/// Mailflare's JMAP takes only an app password (an API key with the `jmap`
/// scope) as the HTTP Basic password, so the account's own password was
/// refused and an artist with the right email and password could not sign in
/// (owner, 2026-10-27). Mailflare's `POST /api/auth/device` trades the email
/// and password, and a two-factor code when the account has one, for a
/// `jmap` device key, listed and revocable under Settings → Devices. The app
/// then signs in with that key exactly as it did with an app password, and
/// keeps the key, never the password.
sealed class DeviceSignInResult {
  const DeviceSignInResult();
}

/// The device key to use as the Basic password.
class DeviceKeyIssued extends DeviceSignInResult {
  final String key;
  const DeviceKeyIssued(this.key);
}

/// The account has two-factor sign-in: ask for the code, then [MailflareDeviceSignIn.withCode].
class DeviceCodeRequired extends DeviceSignInResult {
  final String challengeToken;
  const DeviceCodeRequired(this.challengeToken);
}

/// Not the account password: it may be an app password, which the caller tries as one.
class DeviceCredentialsRefused extends DeviceSignInResult {
  const DeviceCredentialsRefused();
}

/// The two-factor code did not match, or the attempt expired.
class DeviceCodeRefused extends DeviceSignInResult {
  const DeviceCodeRefused();
}

/// The account is disabled (for Fannana: suspended after the plan lapsed).
class DeviceAccountDisabled extends DeviceSignInResult {
  const DeviceAccountDisabled();
}

/// Too many attempts; Mailflare asks to wait a minute.
class DeviceTooManyAttempts extends DeviceSignInResult {
  const DeviceTooManyAttempts();
}

/// No answer, or a server without the endpoint: the caller signs in the old way.
class DeviceSignInUnavailable extends DeviceSignInResult {
  const DeviceSignInUnavailable();
}

class MailflareDeviceSignIn {
  MailflareDeviceSignIn({Dio? dio})
      : _dio = dio ??
            Dio(BaseOptions(
              connectTimeout: const Duration(seconds: 20),
              receiveTimeout: const Duration(seconds: 20),
            ));

  final Dio _dio;

  /// The endpoint on the server the app signs in to, whatever path that
  /// server URL carries.
  static Uri endpoint(Uri baseUrl) => baseUrl.resolve('/api/auth/device');

  /// Mailflare matches the address exactly as stored, in lower case.
  static String normaliseEmail(String email) => email.trim().toLowerCase();

  Future<DeviceSignInResult> withPassword({
    required Uri baseUrl,
    required String email,
    required String password,
    required String deviceName,
  }) =>
      _post(baseUrl, {
        'email': normaliseEmail(email),
        'password': password,
        'deviceName': deviceName,
      }, withCode: false);

  Future<DeviceSignInResult> withCode({
    required Uri baseUrl,
    required String challengeToken,
    required String code,
    required String deviceName,
  }) =>
      _post(baseUrl, {
        'challengeToken': challengeToken,
        'code': code.trim(),
        'deviceName': deviceName,
      }, withCode: true);

  Future<DeviceSignInResult> _post(
    Uri baseUrl,
    Map<String, dynamic> body, {
    required bool withCode,
  }) async {
    try {
      final response = await _dio.postUri<dynamic>(
        endpoint(baseUrl),
        data: body,
        options: Options(
          contentType: Headers.jsonContentType,
          responseType: ResponseType.json,
          validateStatus: (_) => true,
        ),
      );
      return resultFor(response.statusCode ?? 0, response.data, withCode: withCode);
    } on DioException {
      return const DeviceSignInUnavailable();
    }
  }

  /// Signing out: the device key revokes itself (`DELETE /api/auth/device`,
  /// which also drops its push registration), so a key left on a phone that
  /// signed out no longer opens the mailbox. [authorization] is the Basic
  /// header the app signs in with. An app password answers 401 and stays,
  /// as it is the user's to revoke. Never throws; at most five seconds.
  Future<void> revoke({required Uri baseUrl, required String authorization}) async {
    try {
      await _dio.deleteUri<dynamic>(
        endpoint(baseUrl),
        options: Options(
          headers: {'Authorization': authorization},
          sendTimeout: const Duration(seconds: 5),
          receiveTimeout: const Duration(seconds: 5),
          validateStatus: (_) => true,
        ),
      );
    } on DioException {
      // Offline: the key stays listed under Settings → Devices, to revoke there.
    }
  }

  /// What one answer of `POST /api/auth/device` means.
  static DeviceSignInResult resultFor(int status, dynamic data, {required bool withCode}) {
    final json = data is Map ? data : const {};
    if (status == 200) {
      final key = json['key'];
      if (key is String && key.isNotEmpty) return DeviceKeyIssued(key);
      final token = json['challengeToken'];
      if (json['mfaRequired'] == true && token is String && token.isNotEmpty) {
        return DeviceCodeRequired(token);
      }
      return const DeviceSignInUnavailable();
    }
    if (status == 401) {
      return withCode ? const DeviceCodeRefused() : const DeviceCredentialsRefused();
    }
    if (status == 403) return const DeviceAccountDisabled();
    if (status == 429) return const DeviceTooManyAttempts();
    return const DeviceSignInUnavailable();
  }
}
