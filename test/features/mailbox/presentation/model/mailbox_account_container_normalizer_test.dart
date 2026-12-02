import 'package:flutter_test/flutter_test.dart';
import 'package:jmap_dart_client/jmap/core/id.dart';
import 'package:jmap_dart_client/jmap/mail/mailbox/mailbox.dart';
import 'package:jmap_dart_client/jmap/mail/mailbox/namespace.dart';
import 'package:model/mailbox/presentation_mailbox.dart';
import 'package:tmail_ui_user/features/mailbox/presentation/model/mailbox_account_container_normalizer.dart';

PresentationMailbox _mailbox(
  String id, {
  String? name,
  String? parent,
  String? role,
  int sortOrder = 0,
  Namespace? namespace,
}) {
  return PresentationMailbox(
    MailboxId(Id(id)),
    name: MailboxName(name ?? id),
    parentId: parent == null ? null : MailboxId(Id(parent)),
    role: role == null ? null : Role(role),
    sortOrder: SortOrder(sortValue: sortOrder),
    namespace: namespace,
  );
}

PresentationMailbox _find(List<PresentationMailbox> list, String id) =>
    list.firstWhere((mailbox) => mailbox.id.id.value == id);

void main() {
  const normalizer = MailboxAccountContainerNormalizer();

  test('lifts the primary Mailflare account container\'s children to the top', () {
    final result = normalizer.normalize([
      _mailbox('mbx_a', name: 'Ana <ana@fannana.test>', sortOrder: 0),
      _mailbox('xInboxA', name: 'Inbox', parent: 'mbx_a', role: 'inbox', sortOrder: 1),
      _mailbox('xSentA', name: 'Sent', parent: 'mbx_a', role: 'sent', sortOrder: 2),
      _mailbox('xFolderA1', name: 'Collectors', parent: 'mbx_a', sortOrder: 10),
    ]);

    expect(result.map((m) => m.id.id.value), ['xInboxA', 'xSentA', 'xFolderA1']);
    expect(result.every((m) => m.parentId == null), isTrue);
    expect(result.every((m) => m.namespace == null), isTrue);
  });

  test('turns other account containers into team mailboxes', () {
    final result = normalizer.normalize([
      _mailbox('mbx_a', name: 'Ana <ana@fannana.test>', sortOrder: 0),
      _mailbox('xInboxA', parent: 'mbx_a', role: 'inbox', sortOrder: 1),
      _mailbox('mbx_s', name: 'studio@fannana.test', sortOrder: 100),
      _mailbox('xInboxS', parent: 'mbx_s', role: 'inbox', sortOrder: 101),
      _mailbox('xFolderS2', parent: 'mbx_s', sortOrder: 110),
    ]);

    final team = Namespace('TeamMailbox[studio@fannana.test]');
    expect(_find(result, 'mbx_s').namespace, team);
    expect(_find(result, 'mbx_s').parentId, isNull);
    expect(_find(result, 'xInboxS').namespace, team);
    expect(_find(result, 'xInboxS').parentId?.id.value, 'mbx_s');
    expect(_find(result, 'xFolderS2').namespace, team);
    expect(_find(result, 'xInboxA').parentId, isNull);
  });

  test('leaves a conventional JMAP mailbox list untouched', () {
    final mailboxes = [
      _mailbox('inbox', role: 'inbox'),
      _mailbox('projects'),
      _mailbox('projects-2026', parent: 'projects'),
    ];
    expect(normalizer.normalize(mailboxes), same(mailboxes));
  });
}
