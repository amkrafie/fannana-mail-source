import 'package:collection/collection.dart';
import 'package:jmap_dart_client/jmap/mail/mailbox/mailbox.dart';
import 'package:jmap_dart_client/jmap/mail/mailbox/namespace.dart';
import 'package:model/extensions/presentation_mailbox_extension.dart';
import 'package:model/mailbox/mailbox_constants.dart';
import 'package:model/mailbox/presentation_mailbox.dart';

/// Mailflare publishes one role-less "account" mailbox per address the user
/// can read (named `Display <address>`) and nests that address's Inbox, Sent,
/// Drafts… and folders under it. The app expects the user's own system
/// folders at the top level and other people's mailboxes as team mailboxes,
/// so this reshapes the list before the trees are built:
///
/// * the first account container (lowest `sortOrder`, Mailflare lists the
///   primary mailbox first) is dropped and its children move to the top;
/// * every other container becomes a team mailbox root
///   (`TeamMailbox[address]`), with its descendants in the same namespace.
///
/// Lists without such containers (any other JMAP server) are returned as is.
class MailboxAccountContainerNormalizer {
  const MailboxAccountContainerNormalizer();

  List<PresentationMailbox> normalize(List<PresentationMailbox> mailboxes) {
    final containerIds = _accountContainerIds(mailboxes);
    if (containerIds.isEmpty) return mailboxes;

    final containers = mailboxes
        .where((mailbox) => containerIds.contains(mailbox.id))
        .sortedBy<num>((mailbox) => mailbox.sortOrder?.value.value ?? 0);
    final primaryId = containers.first.id;
    final teamNamespaces = {
      for (final container in containers.skip(1))
        container.id: Namespace('$teamMailboxNamespacePrefix${_address(container)}]'),
    };

    final parentOf = {for (final mailbox in mailboxes) mailbox.id: mailbox.parentId};
    MailboxId? containerOf(PresentationMailbox mailbox) {
      MailboxId? current = mailbox.id;
      final seen = <MailboxId>{};
      while (current != null && seen.add(current)) {
        if (containerIds.contains(current)) return current;
        current = parentOf[current];
      }
      return null;
    }

    final result = <PresentationMailbox>[];
    for (final mailbox in mailboxes) {
      if (mailbox.id == primaryId) continue;
      final container = containerOf(mailbox);
      if (container == primaryId && mailbox.parentId == primaryId) {
        result.add(_rebuild(mailbox, parentId: null, namespace: mailbox.namespace));
      } else if (container != null && container != primaryId) {
        result.add(_rebuild(mailbox, parentId: mailbox.parentId, namespace: teamNamespaces[container]));
      } else {
        result.add(mailbox);
      }
    }
    return result;
  }

  /// Personal, top-level, role-less mailboxes with at least one child that has
  /// a role: a mail account, not a folder.
  Set<MailboxId> _accountContainerIds(List<PresentationMailbox> mailboxes) {
    final candidates = {
      for (final mailbox in mailboxes)
        if (!mailbox.hasRole() && mailbox.parentId == null && mailbox.isPersonal) mailbox.id,
    };
    return {
      for (final mailbox in mailboxes)
        if (mailbox.hasRole() && candidates.contains(mailbox.parentId)) mailbox.parentId!,
    };
  }

  /// `Ana <ana@example.com>` → `ana@example.com`; otherwise the name itself.
  String _address(PresentationMailbox container) {
    final name = container.name?.name ?? '';
    final match = RegExp(r'<([^<>]+)>\s*$').firstMatch(name);
    return match?.group(1) ?? name;
  }

  PresentationMailbox _rebuild(
    PresentationMailbox mailbox, {
    required MailboxId? parentId,
    required Namespace? namespace,
  }) {
    return PresentationMailbox(
      mailbox.id,
      name: mailbox.name,
      parentId: parentId,
      role: mailbox.role,
      sortOrder: mailbox.sortOrder,
      totalEmails: mailbox.totalEmails,
      unreadEmails: mailbox.unreadEmails,
      totalThreads: mailbox.totalThreads,
      unreadThreads: mailbox.unreadThreads,
      myRights: mailbox.myRights,
      isSubscribed: mailbox.isSubscribed,
      selectMode: mailbox.selectMode,
      mailboxPath: mailbox.mailboxPath,
      state: mailbox.state,
      namespace: namespace,
      displayName: mailbox.displayName,
      rights: mailbox.rights,
    );
  }
}
