import 'package:core/data/model/source_type/data_source_type.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tmail_ui_user/features/mailbox_dashboard/data/datasource/app_grid_datasource.dart';
import 'package:tmail_ui_user/features/mailbox_dashboard/data/datasource_impl/local_linagora_ecosystem_datasource_impl.dart';
import 'package:tmail_ui_user/features/mailbox_dashboard/data/repository/app_grid_repository_impl.dart';
import 'package:tmail_ui_user/features/mailbox_dashboard/domain/app_dashboard/linagora_applications.dart';
import 'package:tmail_ui_user/features/mailbox_dashboard/domain/linagora_ecosystem/linagora_ecosystem.dart';
import 'package:tmail_ui_user/features/mailbox_dashboard/presentation/providers/linagora_ecosystem_providers.dart';

/// Fannana: `/.well-known/linagora-ecosystem` is behind Cloudflare Access, so
/// the app must never request it.
void main() {
  const jmapUrl = 'https://mail.fannana.net';

  test('the local ecosystem datasource answers an empty ecosystem', () async {
    final ecosystem = await LocalLinagoraEcosystemDatasourceImpl()
        .getLinagoraEcosystem(jmapUrl);

    expect(ecosystem.listAppLinagoraEcosystem, isEmpty);
    expect(ecosystem.sentryConfigEcosystem, isNull);
    expect(ecosystem.calendarUrlTemplate, isNull);
  });

  test('the ecosystem provider uses the local datasource', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    expect(
      container.read(linagoraEcosystemDatasourceProvider),
      isA<LocalLinagoraEcosystemDatasourceImpl>(),
    );
  });

  test('the app grid reads the ecosystem from the local datasource only', () async {
    final local = _FakeAppGridDatasource(LinagoraEcosystem(const {}));
    final repository = AppGridRepositoryImpl({
      DataSourceType.network: _NetworkAppGridDatasource(),
      DataSourceType.local: local,
    });

    final ecosystem = await repository.getLinagoraEcosystem(jmapUrl);

    expect(ecosystem, LinagoraEcosystem(const {}));
    expect(local.calls, 1);
  });
}

class _FakeAppGridDatasource extends AppGridDatasource {
  final LinagoraEcosystem _ecosystem;
  int calls = 0;

  _FakeAppGridDatasource(this._ecosystem);

  @override
  Future<LinagoraApplications> getLinagoraApplicationsFromEnvironment(String path) =>
      throw UnimplementedError();

  @override
  Future<LinagoraEcosystem> getLinagoraEcosystem(String baseUrl) async {
    calls++;
    return _ecosystem;
  }
}

class _NetworkAppGridDatasource extends AppGridDatasource {
  @override
  Future<LinagoraApplications> getLinagoraApplicationsFromEnvironment(String path) =>
      throw UnimplementedError();

  @override
  Future<LinagoraEcosystem> getLinagoraEcosystem(String baseUrl) =>
      fail('the network ecosystem endpoint must not be called');
}
