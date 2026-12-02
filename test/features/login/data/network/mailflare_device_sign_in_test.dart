// Fannana: signing in with the account password (MailflareDeviceSignIn),
// against a fake Mailflare `POST /api/auth/device`.
import 'dart:convert';
import 'dart:io';
import 'package:tmail_ui_user/features/login/data/network/mailflare_device_sign_in.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late HttpServer server;
  late Uri base;
  final seen = <Map<String, dynamic>>[];
  setUp(() async {
    seen.clear();
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    base = Uri.parse('http://127.0.0.1:${server.port}/jmap');
    server.listen((req) async {
      final raw = await utf8.decoder.bind(req).join();
      final body = raw.isEmpty ? <String, dynamic>{} : jsonDecode(raw) as Map<String, dynamic>;
      seen.add({'path': req.uri.path, if (req.method != 'POST') 'method': req.method, if (req.method != 'POST') 'auth': req.headers.value('authorization'), ...body});
      void send(int status, Object json) { req.response..statusCode = status..headers.contentType = ContentType.json..write(jsonEncode(json)); req.response.close(); }
      if (req.uri.path != '/api/auth/device') return send(404, {'error': 'Not found'});
      if (req.method == 'DELETE') return send(req.headers.value('authorization') == 'Basic a2V5' ? 200 : 401, {'ok': true});
      if (body['code'] != null) return body['code'] == '123456' ? send(200, {'ok': true, 'key': 'dev_key_2'}) : send(401, {'error': 'That code did not match'});
      switch (body['email']) {
        case 'store-review@fannana.net': return body['password'] == 'right' ? send(200, {'ok': true, 'key': 'dev_key_1'}) : send(401, {'error': 'Invalid credentials'});
        case 'mfa@fannana.net': return send(200, {'ok': true, 'mfaRequired': true, 'challengeToken': 'challenge-token-1'});
        case 'off@fannana.net': return send(403, {'error': 'Account disabled'});
        default: return send(429, {'error': 'Too many'});
      }
    });
  });
  tearDown(() => server.close(force: true));
  final client = MailflareDeviceSignIn();

  test('the endpoint is on the server root, whatever path the URL has', () {
    expect(MailflareDeviceSignIn.endpoint(Uri.parse('https://mail.fannana.net')).toString(), 'https://mail.fannana.net/api/auth/device');
    expect(MailflareDeviceSignIn.endpoint(Uri.parse('https://mail.fannana.net/jmap/session')).toString(), 'https://mail.fannana.net/api/auth/device');
  });

  test('the account password, with the email lower-cased, gives a device key', () async {
    final r = await client.withPassword(baseUrl: base, email: '  Store-Review@Fannana.net ', password: 'right', deviceName: 'Fannana Mail (iPhone)');
    expect(r, isA<DeviceKeyIssued>());
    expect((r as DeviceKeyIssued).key, 'dev_key_1');
    expect(seen.single, {'path': '/api/auth/device', 'email': 'store-review@fannana.net', 'password': 'right', 'deviceName': 'Fannana Mail (iPhone)'});
  });

  test('a wrong password is refused (the caller then tries it as an app password)', () async {
    expect(await client.withPassword(baseUrl: base, email: 'store-review@fannana.net', password: 'mf_app_password', deviceName: 'x'), isA<DeviceCredentialsRefused>());
  });

  test('two-factor: a challenge, then the code gives the key; a wrong code is refused', () async {
    final r = await client.withPassword(baseUrl: base, email: 'mfa@fannana.net', password: 'p', deviceName: 'x');
    expect((r as DeviceCodeRequired).challengeToken, 'challenge-token-1');
    expect(((await client.withCode(baseUrl: base, challengeToken: 'challenge-token-1', code: ' 123456 ', deviceName: 'x')) as DeviceKeyIssued).key, 'dev_key_2');
    expect(await client.withCode(baseUrl: base, challengeToken: 'challenge-token-1', code: '000000', deviceName: 'x'), isA<DeviceCodeRefused>());
  });

  test('disabled, too many attempts, and an unreachable server', () async {
    expect(await client.withPassword(baseUrl: base, email: 'off@fannana.net', password: 'p', deviceName: 'x'), isA<DeviceAccountDisabled>());
    expect(await client.withPassword(baseUrl: base, email: 'busy@fannana.net', password: 'p', deviceName: 'x'), isA<DeviceTooManyAttempts>());
    await server.close(force: true);
    expect(await client.withPassword(baseUrl: base, email: 'store-review@fannana.net', password: 'right', deviceName: 'x'), isA<DeviceSignInUnavailable>());
  });

  test('an older server without the endpoint falls back', () {
    expect(MailflareDeviceSignIn.resultFor(404, {'error': 'Not found'}, withCode: false), isA<DeviceSignInUnavailable>());
    expect(MailflareDeviceSignIn.resultFor(200, '<html>', withCode: false), isA<DeviceSignInUnavailable>());
  });

  test('signing out revokes the device key with the Basic header the app uses', () async {
    await client.revoke(baseUrl: base, authorization: 'Basic a2V5');
    expect(seen.single, {'path': '/api/auth/device', 'method': 'DELETE', 'auth': 'Basic a2V5'});
  });

  test('revoking never throws, even with the server gone', () async {
    await server.close(force: true);
    await client.revoke(baseUrl: base, authorization: 'Basic a2V5');
  });
}
