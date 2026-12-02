// Fannana: the mailbox menu header fits Calendar and Drive on a small phone.
import 'package:core/presentation/resources/image_paths.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:tmail_ui_user/features/mailbox/presentation/widgets/mailbox_app_bar.dart';

import '../../../../fixtures/widget_fixtures.dart';

void main() {
  setUp(() => Get.put(ImagePaths()));
  tearDown(Get.reset);

  for (final width in [320.0, 390.0]) {
    testWidgets('fits at $width wide with every button', (tester) async {
      await WidgetFixtures.setupResponsive(tester, logicalSize: Size(width, 700));
      addTearDown(() => WidgetFixtures.resetResponsive(tester));
      var opened = '';
      await tester.pumpWidget(WidgetFixtures.makeTestableWidget(
        child: SizedBox(
          width: width * 0.85, // the menu drawer is narrower than the screen
          child: MailboxAppBar(
            imagePaths: ImagePaths(),
            username: 'store-review@fannana.net',
            openSettingsAction: () {},
            openContactSupportAction: () {},
            openCalendarAction: (_) => opened = 'calendar',
            openDriveAction: (_) => opened = 'drive',
          ),
        ),
      ));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(find.byKey(const ValueKey('fannana_open_calendar_button')));
      expect(opened, 'calendar');
      await tester.tap(find.byKey(const ValueKey('fannana_open_drive_button')));
      expect(opened, 'drive');
    });
  }

  testWidgets('without the server offering them, neither button shows', (tester) async {
    await tester.pumpWidget(WidgetFixtures.makeTestableWidget(
      child: MailboxAppBar(imagePaths: ImagePaths(), username: 'store-review@fannana.net'),
    ));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('fannana_open_calendar_button')), findsNothing);
    expect(find.byKey(const ValueKey('fannana_open_drive_button')), findsNothing);
  });
}
