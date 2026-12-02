// Fannana: Calendar from the app (CalendarApi, expansion of repeating events),
// against a fake Mailflare calendar API.
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tmail_ui_user/features/calendar/data/calendar_api.dart';

Map<String, dynamic> _row(String id, DateTime start, Duration length, {String repeat = 'none', String repeatDays = '[]', String excluded = '[]', DateTime? until, int? anchor}) => {
      'id': id,
      'title': 'Bridal $id',
      'description': '',
      'location': 'Khobar',
      'attendees': '["a@b.co"]',
      'color': 'pink',
      'repeat': repeat,
      'repeatDays': repeatDays,
      'repeatAnchorDay': anchor,
      'repeatUntil': until?.toUtc().toIso8601String(),
      'excludedOccurrences': excluded,
      'timeZone': 'Asia/Riyadh',
      'startsAt': start.toUtc().toIso8601String(),
      'endsAt': start.add(length).toUtc().toIso8601String(),
    };

CalendarEvent _event(String id, DateTime start, {String repeat = 'none', String repeatDays = '[]', String excluded = '[]', DateTime? until, int? anchor}) =>
    CalendarEvent.fromJson(_row(id, start, const Duration(hours: 2), repeat: repeat, repeatDays: repeatDays, excluded: excluded, until: until, anchor: anchor));

void main() {
  group('reading Mailflare rows', () {
    test('JSON text lists and dates become values', () {
      final event = _event('e1', DateTime(2026, 11, 1, 10), repeat: 'weekdays', repeatDays: '[0,1,2]', excluded: '[123]');
      expect(event.attendees, ['a@b.co']);
      expect(event.repeat, CalendarRepeat.weekdays);
      expect(event.repeatDays, [0, 1, 2]);
      expect(event.excludedOccurrences, {123});
      expect(event.startsAt, DateTime(2026, 11, 1, 10));
      expect(event.duration, const Duration(hours: 2));
    });
  });

  group('expanding into occurrences', () {
    final from = DateTime(2026, 11, 1);
    final to = DateTime(2026, 11, 15);

    test('a single event inside the range, once; outside, not at all', () {
      final list = CalendarApi.expand([_event('a', DateTime(2026, 11, 3, 9)), _event('b', DateTime(2026, 12, 3, 9))], from, to);
      expect(list.map((o) => o.id), ['a']);
      expect(list.single.isRepeating, isFalse);
    });

    test('a weekly series from before the range, with an occurrence moved away', () {
      final start = DateTime(2026, 10, 6, 18); // a Tuesday
      final skipped = DateTime(2026, 11, 3, 18).millisecondsSinceEpoch;
      final list = CalendarApi.expand([_event('w', start, repeat: 'weekly', excluded: '[$skipped]')], from, to);
      expect(list.map((o) => o.startsAt), [DateTime(2026, 11, 10, 18)]);
      expect(list.single.id, 'w@${DateTime(2026, 11, 10, 18).millisecondsSinceEpoch}');
    });

    test('a daily series stops at its end', () {
      final list = CalendarApi.expand([_event('d', DateTime(2026, 11, 10, 8), repeat: 'daily', until: DateTime(2026, 11, 13))], from, to);
      expect(list.map((o) => o.startsAt.day), [10, 11, 12]);
    });

    test('Sunday to Thursday skips Friday and Saturday', () {
      final list = CalendarApi.expand([_event('k', DateTime(2026, 11, 1, 9), repeat: 'weekdays', repeatDays: '[0,1,2,3,4]')], from, DateTime(2026, 11, 8));
      // 1 Nov 2026 is a Sunday.
      expect(list.map((o) => o.startsAt.day), [1, 2, 3, 4, 5]);
    });

    test('a monthly series on the 31st falls on the last day of shorter months', () {
      final list = CalendarApi.expand([_event('m', DateTime(2026, 1, 31, 12), repeat: 'monthly', anchor: 31)], DateTime(2026, 2, 1), DateTime(2026, 5, 1));
      expect(list.map((o) => '${o.startsAt.month}/${o.startsAt.day}'), ['2/28', '3/31', '4/30']);
    });

    test('an old daily series still reaches today without walking every day', () {
      final list = CalendarApi.expand([_event('old', DateTime(2020, 1, 1, 7), repeat: 'daily')], from, DateTime(2026, 11, 3));
      expect(list.map((o) => o.startsAt), [DateTime(2026, 11, 1, 7), DateTime(2026, 11, 2, 7)]);
    });

    test('an event that started before the range but is still on shows', () {
      final list = CalendarApi.expand([_event('late', DateTime(2026, 10, 31, 23))], from, to);
      expect(list.single.id, 'late');
    });
  });

  test('what the app sends', () {
    final draft = CalendarEventDraft(title: ' Henna ', startsAt: DateTime.utc(2026, 11, 1, 7), endsAt: DateTime.utc(2026, 11, 1, 9), repeat: CalendarRepeat.monthly);
    expect(draft.toJson(), {
      'title': 'Henna',
      'startsAt': '2026-11-01T07:00:00.000Z',
      'endsAt': '2026-11-01T09:00:00.000Z',
      'location': '',
      'description': '',
      'repeat': 'monthly',
      'repeatAnchorDay': 1,
    });
    expect(CalendarEventDraft(title: 'x', startsAt: DateTime.utc(2026), endsAt: DateTime.utc(2026), repeat: CalendarRepeat.weekdays).toJson()['repeatDays'], [0, 1, 2, 3, 4]);
    expect(CalendarEventDraft(title: 'x', startsAt: DateTime.utc(2026), endsAt: DateTime.utc(2026), repeat: CalendarRepeat.weekdays, repeatDays: const [6]).toJson()['repeatDays'], [6]);
  });

  group('the API', () {
    late HttpServer server;
    late CalendarApi api;
    final seen = <Map<String, dynamic>>[];
    setUp(() async {
      seen.clear();
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      api = CalendarApi(Dio(), 'http://127.0.0.1:${server.port}/api/calendar');
      server.listen((req) async {
        final raw = await utf8.decoder.bind(req).join();
        seen.add({'method': req.method, 'path': req.uri.path, 'query': req.uri.queryParameters, 'body': raw.isEmpty ? null : jsonDecode(raw)});
        void send(int status, Object json) {
          req.response
            ..statusCode = status
            ..headers.contentType = ContentType.json
            ..write(jsonEncode(json));
          req.response.close();
        }
        if (req.method == 'GET') return send(200, {'events': [_row('e1', DateTime(2026, 11, 2, 10), const Duration(hours: 1))]});
        if (req.method == 'POST' && (jsonDecode(raw) as Map)['title'] == '') return send(400, {'error': 'Enter a title and valid event times'});
        return send(200, {'ok': true});
      });
    });
    tearDown(() => server.close(force: true));

    test('lists a range', () async {
      final events = await api.events(DateTime.utc(2026, 11, 1), DateTime.utc(2026, 11, 15));
      expect(events.single.id, 'e1');
      expect(seen.single['query'], {'start': '2026-11-01T00:00:00.000Z', 'end': '2026-11-15T00:00:00.000Z'});
    });

    test('changes and deletes by occurrence id, encoded', () async {
      await api.update('evt_1@1700000000000', CalendarEventDraft(title: 'x', startsAt: DateTime.utc(2026), endsAt: DateTime.utc(2026, 1, 1, 1)));
      await api.delete('evt_1@1700000000000');
      expect(seen.map((r) => '${r['method']} ${r['path']}'), ['PATCH /api/calendar/events/evt_1@1700000000000', 'DELETE /api/calendar/events/evt_1@1700000000000']);
    });

    test('reports the server error', () async {
      await expectLater(
        api.create(CalendarEventDraft(title: '', startsAt: DateTime.utc(2026), endsAt: DateTime.utc(2026))),
        throwsA(isA<CalendarException>().having((e) => e.message, 'message', 'Enter a title and valid event times')),
      );
    });
  });
}
