import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:tmail_ui_user/features/mailbox_dashboard/data/datasource/linagora_ecosystem_datasource.dart';
import 'package:tmail_ui_user/features/mailbox_dashboard/data/datasource_impl/local_linagora_ecosystem_datasource_impl.dart';
import 'package:tmail_ui_user/features/mailbox_dashboard/data/repository/linagora_ecosystem_repository_impl.dart';
import 'package:tmail_ui_user/features/mailbox_dashboard/domain/repository/linagora_ecosystem_repository.dart';
import 'package:tmail_ui_user/features/mailbox_dashboard/domain/usecases/get_linagora_system_interactor.dart';

part 'linagora_ecosystem_providers.g.dart';

/// Ecosystem data layer, wired in Riverpod instead of a GetX binding.
///
/// Every stage stays nullable so a screen reached before the network bindings
/// are registered fails closed (no ecosystem, hidden premium CTA) rather than
/// throwing out of a provider body.
///
/// Fannana: served locally. The server publishes no ecosystem and
/// `/.well-known/linagora-ecosystem` is behind Cloudflare Access, so the
/// remote fetch only ever returned the Access login page.
@riverpod
LinagoraEcosystemDatasource? linagoraEcosystemDatasource(Ref ref) {
  return LocalLinagoraEcosystemDatasourceImpl();
}

@riverpod
LinagoraEcosystemRepository? linagoraEcosystemRepository(Ref ref) {
  final datasource = ref.watch(linagoraEcosystemDatasourceProvider);
  return datasource == null ? null : LinagoraEcosystemRepositoryImpl(datasource);
}

@riverpod
GetLinagoraEcosystemInteractor? getLinagoraEcosystemInteractor(Ref ref) {
  final repository = ref.watch(linagoraEcosystemRepositoryProvider);
  return repository == null ? null : GetLinagoraEcosystemInteractor(repository);
}
