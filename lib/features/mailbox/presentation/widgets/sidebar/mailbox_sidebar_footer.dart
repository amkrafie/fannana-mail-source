import 'package:core/presentation/extensions/color_extension.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:jmap_dart_client/jmap/quotas/quota.dart';
import 'package:linagora_design_flutter/linagora_design_flutter.dart';
import 'package:tmail_ui_user/features/base/widget/application_version_widget.dart';
import 'package:tmail_ui_user/features/mailbox_dashboard/presentation/controller/mailbox_dashboard_controller.dart';
import 'package:tmail_ui_user/features/mailbox_dashboard/presentation/extensions/premium_cta_context_extension.dart';
import 'package:tmail_ui_user/features/paywall/presentation/extensions/premium_cta_ref_extension.dart';
import 'package:tmail_ui_user/features/paywall/presentation/providers/premium_cta_provider.dart';
import 'package:tmail_ui_user/features/quotas/domain/extensions/quota_extensions.dart';
import 'package:tmail_ui_user/features/quotas/domain/state/get_quotas_state.dart';
import 'package:tmail_ui_user/features/quotas/presentation/quotas_controller.dart';
import 'package:tmail_ui_user/main/localizations/app_localizations.dart';
import 'package:tmail_ui_user/main/utils/app_config.dart';
import 'package:tmail_ui_user/main/utils/app_utils.dart';

class MailboxSidebarFooter extends StatelessWidget {

  final bool isDesktop;
  final bool showIncreaseSpaceButton;

  const MailboxSidebarFooter({
    super.key,
    this.isDesktop = false,
    this.showIncreaseSpaceButton = false,
  });

  QuotasController get controller => Get.find<QuotasController>();

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final dashboardController = controller.mailboxDashBoardController;
      final octetQuota = dashboardController.octetsQuota.value;
      final premiumContext = dashboardController.currentPremiumCtaContext;

      return Consumer(
        builder: (context, ref, _) {
          final premiumState = ref.watchWebPremiumCta(premiumContext);
          return LinagoraSidebarFooter(
            children: [
              if (octetQuota?.isStorageUsageIndicatorAppear == true)
                _buildStorage(context, octetQuota!),
              if (_isIncreaseSpaceDisplayed(
                dashboardController,
                premiumState,
              ))
                LinagoraSidebarUpsellButton(
                  label: AppLocalizations.of(context).increaseYourSpace,
                  semanticLabel: AppLocalizations.of(context).increaseYourSpace,
                  iconWidget: SvgPicture.asset(
                    controller.imagePaths.icPremium,
                    fit: BoxFit.contain,
                  ),
                  expanded: !isDesktop,
                  onPressed: () => _handleIncreaseSpacePressed(
                    dashboardController,
                    ref,
                  ),
                ),
              ApplicationVersionWidget(
                title: '${AppLocalizations.of(context).version.toLowerCase()} ',
                // The source link shares the version's line, so the footer
                // keeps its height and the folder list above keeps its room
                // (a taller footer hid the team mailbox root from the web
                // integration test tap_team_mailbox_root_test).
                builder: (context, version) => Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(child: LinagoraSidebarVersion(text: version)),
                    const _SourceCodeLink(),
                  ],
                ),
              ),
            ],
          );
        },
      );
    });
  }

  Widget _buildStorage(BuildContext context, Quota octetQuota) {
    return LinagoraSidebarStorage(
      label: AppLocalizations.of(context).storageQuotas,
      progress: octetQuota.usedStoragePercent,
      progressState: _storageProgressState(octetQuota),
      status: octetQuota.getQuotasStateTitle(context),
      statusState: octetQuota.isHardLimitReached
        ? LinagoraSidebarStorageStatusState.error
        : LinagoraSidebarStorageStatusState.normal,
      iconWidget: SvgPicture.asset(
        controller.imagePaths.icQuotas,
        colorFilter: LinagoraSidebarStyle.of(context)
            .resolvedStorageIconForeground
            .asFilter(),
        fit: BoxFit.contain,
      ),
      trailing: Obx(() {
        final isLoading = controller.viewState.value.fold(
          (failure) => false,
          (success) => success is GetQuotasLoading,
        );

        return LinagoraSidebarStorageReloadAction(
          isLoading: isLoading,
          onPressed: controller.reloadQuota,
          semanticLabel: AppLocalizations.of(context).refresh,
          iconWidget: SvgPicture.asset(
            controller.imagePaths.icRefreshQuotas,
            colorFilter: LinagoraSidebarStyle.of(context)
                .resolvedStorageIconForeground
                .asFilter(),
            fit: BoxFit.contain,
          ),
        );
      }),
    );
  }

  LinagoraSidebarStorageProgressState _storageProgressState(
    Quota octetQuota,
  ) {
    if (octetQuota.isHardLimitReached) {
      return LinagoraSidebarStorageProgressState.full;
    }
    if (octetQuota.isWarnLimitReached) {
      return LinagoraSidebarStorageProgressState.warning;
    }
    return LinagoraSidebarStorageProgressState.normal;
  }

  bool _isIncreaseSpaceDisplayed(
    MailboxDashBoardController dashboardController,
    PremiumCtaState premiumState,
  ) {
    if (!showIncreaseSpaceButton) return false;
    if (dashboardController.octetsQuota.value?.storageAvailable != true) {
      return false;
    }

    return premiumState is PremiumCtaAvailable;
  }

  void _handleIncreaseSpacePressed(
    MailboxDashBoardController dashboardController,
    WidgetRef ref,
  ) {
    ref.openPremiumCta(dashboardController.currentPremiumCtaContext);
  }
}

/// A link to Fannana Mail's source, after the version on the sidebar's last
/// line, on every platform. Twake Mail is AGPL-3.0, so whoever receives the
/// app must be able to get its source (docs/fannana/ios-release.md
/// «Licence»); App Review's request of 2026-12-02 (docs/fannana/app-review.md)
/// asks for third-party material to be shown as licensed. Opens in the
/// browser. It takes the version's own type size and line height, so the
/// line is no taller than the version alone.
class _SourceCodeLink extends StatelessWidget {
  const _SourceCodeLink();

  @override
  Widget build(BuildContext context) {
    final label = AppLocalizations.of(context).fannanaSourceCode;
    final style = LinagoraTextTheme.material().labelSmall?.copyWith(
      color: LinagoraSidebarStyle.of(context).resolvedStorageVersionForeground,
      fontSize: 11,
      fontWeight: FontWeight.w400,
      height: 14 / 11,
      letterSpacing: 0,
      decoration: TextDecoration.underline,
    );
    // The Text gives the node its label and the InkWell its tap action; only
    // the link role is added here, so VoiceOver and TalkBack can activate it.
    return Flexible(
      child: Semantics(
        link: true,
        child: InkWell(
          onTap: () => AppUtils.launchLink(AppConfig.sourceCodeUrl),
          child: Padding(
            padding: const EdgeInsetsDirectional.only(start: 6),
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: style,
            ),
          ),
        ),
      ),
    );
  }
}
