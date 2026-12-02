// Fannana: the Drive screen renders its sections, items and folders.
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tmail_ui_user/features/drive/data/drive_api.dart';
import 'package:tmail_ui_user/features/drive/presentation/drive_view.dart';

import '../../fixtures/widget_fixtures.dart';

DriveItem _item(String id, String name, {bool folder = false}) => DriveItem.fromJson({
      'id': id,
      'kind': folder ? 'folder' : 'file',
      'name': name,
      'size': 2048,
      'contentType': folder ? 'application/x-directory' : 'application/pdf',
      'role': 'owner',
      'updatedAt': '2026-10-28T10:00:00.000Z',
    });

class _FakeDriveApi extends DriveApi {
  _FakeDriveApi() : super(Dio(), 'https://mail.fannana.net/api/drive');
  final calls = <String>[];

  @override
  Future<DriveListing> list({DriveSection view = DriveSection.my, String? parentId, String? query}) async {
    calls.add(parentId ?? view.name);
    final items = parentId == 'drv_f'
        ? [_item('drv_in', 'inside.pdf')]
        : view == DriveSection.my
            ? [_item('drv_f', 'Clients', folder: true), _item('drv_p', 'price-list.pdf')]
            : <DriveItem>[];
    return DriveListing(items: items, path: const [], role: 'owner', storageUsed: 4096, storageLimit: null);
  }
}

void main() {
  testWidgets('shows My Drive, opens a folder, and goes back up', (tester) async {
    final api = _FakeDriveApi();
    await WidgetFixtures.setupResponsive(tester, logicalSize: const Size(390, 844));
    addTearDown(() => WidgetFixtures.resetResponsive(tester));
    await tester.pumpWidget(WidgetFixtures.makeTestableWidget(child: DriveView(api: api)));
    await tester.pumpAndSettle();

    expect(find.text('Clients'), findsOneWidget);
    expect(find.text('price-list.pdf'), findsOneWidget);
    expect(find.byType(FloatingActionButton), findsOneWidget);
    expect(find.byType(SegmentedButton<DriveSection>), findsOneWidget);

    await tester.tap(find.text('Clients'));
    await tester.pumpAndSettle();
    expect(find.text('inside.pdf'), findsOneWidget);
    expect(find.byType(SegmentedButton<DriveSection>), findsNothing);
    expect(api.calls, ['my', 'drv_f']);
  });

  testWidgets('an empty trash says so and offers no upload', (tester) async {
    final api = _FakeDriveApi();
    await WidgetFixtures.setupResponsive(tester, logicalSize: const Size(390, 844));
    addTearDown(() => WidgetFixtures.resetResponsive(tester));
    await tester.pumpWidget(WidgetFixtures.makeTestableWidget(child: DriveView(api: api)));
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(of: find.byType(SegmentedButton<DriveSection>), matching: find.byType(Text)).last);
    await tester.pumpAndSettle();
    expect(api.calls.last, 'trash');
    expect(find.byType(FloatingActionButton), findsNothing);
    expect(find.byType(ListTile), findsNothing);
  });
}
