import 'package:tmail_ui_user/features/mailbox_dashboard/data/datasource/linagora_ecosystem_datasource.dart';
import 'package:tmail_ui_user/features/mailbox_dashboard/domain/linagora_ecosystem/linagora_ecosystem.dart';

/// Fannana: the Mailflare server publishes no Linagora ecosystem, and
/// `/.well-known/linagora-ecosystem` sits behind Cloudflare Access, so asking
/// for it gets a 302 to the Access login page. Answer with an empty ecosystem
/// instead of making that request; the handlers treat it as 'nothing
/// configured' (no Sentry, Drive, Scribe, workplace or calendar overrides).
class LocalLinagoraEcosystemDatasourceImpl extends LinagoraEcosystemDatasource {
  @override
  Future<LinagoraEcosystem> getLinagoraEcosystem(String baseUrl) {
    return Future.value(LinagoraEcosystem(const {}));
  }
}
