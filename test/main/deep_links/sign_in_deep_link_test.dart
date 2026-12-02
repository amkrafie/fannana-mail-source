import 'package:flutter_test/flutter_test.dart';
import 'package:tmail_ui_user/main/deep_links/deep_link_action_type.dart';
import 'package:tmail_ui_user/main/deep_links/deep_links_manager.dart';
import 'package:tmail_ui_user/main/deep_links/sign_in_deep_link_data.dart';

void main() {
  final manager = DeepLinksManager();

  group('Mailflare sign-in QR link', () {
    test('parses server, email and app password', () {
      final data = manager.parseDeepLink(
        'mailflare://signin?server=https%3A%2F%2Fmail.example.com&email=ana%40example.com&key=mf_abc123',
      );

      expect(data, isA<SignInDeepLinkData>());
      data as SignInDeepLinkData;
      expect(data.actionType, DeepLinkActionType.signIn);
      expect(data.server, 'https://mail.example.com');
      expect(data.email, 'ana@example.com');
      expect(data.appPassword, 'mf_abc123');
    });

    test('keeps encoded separators inside the key', () {
      final data = manager.parseDeepLink(
        'fannanamail://signin?server=https%3A%2F%2Fmail.example.com&key=a%26b%3Dc',
      ) as SignInDeepLinkData;

      expect(data.appPassword, 'a&b=c');
      expect(data.email, isNull);
    });

    test('rejects links without a key or with a non-https server', () {
      expect(
        manager.parseDeepLink('mailflare://signin?server=https%3A%2F%2Fmail.example.com'),
        isNull,
      );
      expect(
        manager.parseDeepLink('mailflare://signin?server=http%3A%2F%2Fmail.example.com&key=k'),
        isNull,
      );
    });

    test('rejects the sign-in action on an unknown scheme', () {
      expect(
        manager.parseDeepLink('https://signin?server=https%3A%2F%2Fmail.example.com&key=k'),
        isNull,
      );
    });

    test('never prints the app password', () {
      final data = SignInDeepLinkData(
        server: 'https://mail.example.com',
        appPassword: 'secret-key',
      );
      expect(data.toString(), isNot(contains('secret-key')));
    });
  });
}
