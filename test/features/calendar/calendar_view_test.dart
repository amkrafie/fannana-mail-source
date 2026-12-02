// Fannana: the Calendar screen lists days and opens an event.
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tmail_ui_user/features/calendar/data/calendar_api.dart';
import 'package:tmail_ui_user/features/calendar/presentation/calendar_view.dart';

import '../../fixtures/widget_fixtures.dart';

CalendarEvent _event(String id, String title, DateTime start, {String repeat = 'none'}) => CalendarEvent.fromJson({
      'id': id,
      'title': title,
      'location': 'Khobar',
      'repeat': repeat,
      'startsAt': start.toUtc().toIso8601String(),
      'endsAt': start.add(const Duration(hours: 1)).toUtc().toIso8601String(),
    });

class _FakeCalendarApi extends CalendarApi {
  _FakeCalendarApi(this.rows) : super(Dio(), 'https://mail.fannana.net/api/calendar');
  final List<CalendarEvent> rows;
  final ranges = <DateTime>[];

  @override
  Future<List<CalendarEvent>> events(DateTime start, DateTime end) async {
    ranges.add(start);
    return rows;
  }
}

void main() {
  final now = DateTime(2026, 11, 1, 9);

  testWidgets('lists the next two weeks by day, and moves on', (tester) async {
    final api = _FakeCalendarApi([
      _event('a', 'Bridal makeup', DateTime(2026, 11, 2, 16)),
      _event('b', 'Henna night', DateTime(2026, 11, 1, 20), repeat: 'weekly'),
    ]);
    await WidgetFixtures.setupResponsive(tester, logicalSize: const Size(390, 844));
    addTearDown(() => WidgetFixtures.resetResponsive(tester));
    await tester.pumpWidget(WidgetFixtures.makeTestableWidget(child: CalendarView(api: api, now: now)));
    await tester.pumpAndSettle();

    expect(find.text('Bridal makeup'), findsOneWidget);
    expect(find.text('Henna night'), findsNWidgets(2)); // 1 and 8 November
    expect(find.byIcon(Icons.repeat), findsNWidgets(2));

    await tester.tap(find.byIcon(Icons.chevron_right));
    await tester.pumpAndSettle();
    expect(api.ranges.last, DateTime(2026, 11, 15));
  });

  testWidgets('tapping an event shows it with edit and delete', (tester) async {
    final api = _FakeCalendarApi([_event('a', 'Bridal makeup', DateTime(2026, 11, 2, 16))]);
    await WidgetFixtures.setupResponsive(tester, logicalSize: const Size(390, 844));
    addTearDown(() => WidgetFixtures.resetResponsive(tester));
    await tester.pumpWidget(WidgetFixtures.makeTestableWidget(child: CalendarView(api: api, now: now)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bridal makeup'));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.delete_outline), findsOneWidget);
    expect(find.byIcon(Icons.edit_outlined), findsOneWidget);
  });

  testWidgets('an empty fortnight says so', (tester) async {
    await WidgetFixtures.setupResponsive(tester, logicalSize: const Size(360, 700));
    addTearDown(() => WidgetFixtures.resetResponsive(tester));
    await tester.pumpWidget(WidgetFixtures.makeTestableWidget(child: CalendarView(api: _FakeCalendarApi(const []), now: now)));
    await tester.pumpAndSettle();
    expect(find.byType(ListTile), findsNothing);
    expect(find.byType(FloatingActionButton), findsOneWidget);
  });
}
