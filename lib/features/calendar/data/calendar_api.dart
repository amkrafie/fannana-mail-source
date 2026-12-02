import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';

/// Fannana: Mailflare's Calendar, from the app.
///
/// Mailflare advertises Calendar to the app's device key in the JMAP session
/// (`net:fannana:params:jmap:calendar` with `apiUrl`), and its calendar routes
/// take that device key, so these calls go through the app's authenticated
/// [Dio], as Drive's do.
enum CalendarRepeat { none, daily, weekly, monthly, weekdays }

/// One stored event or series, as Mailflare returns it.
class CalendarEvent {
  final String id;
  final String title;
  final String description;
  final String location;
  final List<String> attendees;
  final String color;
  final CalendarRepeat repeat;
  final List<int> repeatDays;
  final int? repeatAnchorDay;
  final DateTime? repeatUntil;
  final Set<int> excludedOccurrences;
  final String? timeZone;
  final DateTime startsAt;
  final DateTime endsAt;

  const CalendarEvent({
    required this.id,
    required this.title,
    required this.description,
    required this.location,
    required this.attendees,
    required this.color,
    required this.repeat,
    required this.repeatDays,
    required this.repeatAnchorDay,
    required this.repeatUntil,
    required this.excludedOccurrences,
    required this.timeZone,
    required this.startsAt,
    required this.endsAt,
  });

  Duration get duration => endsAt.difference(startsAt);

  factory CalendarEvent.fromJson(Map<String, dynamic> json) => CalendarEvent(
        id: json['id'] as String,
        title: (json['title'] as String?) ?? '',
        description: (json['description'] as String?) ?? '',
        location: (json['location'] as String?) ?? '',
        attendees: _stringList(json['attendees']),
        color: (json['color'] as String?) ?? 'blue',
        repeat: CalendarRepeat.values.firstWhere((value) => value.name == json['repeat'], orElse: () => CalendarRepeat.none),
        repeatDays: _intList(json['repeatDays']),
        repeatAnchorDay: (json['repeatAnchorDay'] as num?)?.toInt(),
        repeatUntil: _date(json['repeatUntil']),
        excludedOccurrences: _intList(json['excludedOccurrences']).toSet(),
        timeZone: json['timeZone'] as String?,
        startsAt: _date(json['startsAt'])!,
        endsAt: _date(json['endsAt'])!,
      );

  static DateTime? _date(dynamic value) {
    if (value is String) return DateTime.tryParse(value)?.toLocal();
    if (value is num) return DateTime.fromMillisecondsSinceEpoch(value.toInt()).toLocal();
    return null;
  }

  /// Mailflare keeps these lists as JSON text in the row.
  static List<dynamic> _list(dynamic value) {
    if (value is List) return value;
    if (value is String && value.isNotEmpty) {
      try {
        final parsed = jsonDecode(value);
        if (parsed is List) return parsed;
      } catch (_) {}
    }
    return const [];
  }

  static List<String> _stringList(dynamic value) => _list(value).whereType<String>().toList();
  static List<int> _intList(dynamic value) => _list(value).whereType<num>().map((n) => n.toInt()).toList();
}

/// One time an event happens: the event itself, or one occurrence of a series.
class CalendarOccurrence {
  final CalendarEvent event;
  final DateTime startsAt;
  final DateTime endsAt;

  const CalendarOccurrence(this.event, this.startsAt, this.endsAt);

  bool get isRepeating => event.repeat != CalendarRepeat.none;

  /// Mailflare's id for this occurrence: `<series>@<epoch ms>`, or the event id.
  String get id => isRepeating ? '${event.id}@${startsAt.millisecondsSinceEpoch}' : event.id;
}

class CalendarException implements Exception {
  final int? statusCode;
  final String? message;
  const CalendarException(this.statusCode, this.message);

  @override
  String toString() => 'CalendarException($statusCode, $message)';
}

/// What the app sends to create or change an event.
class CalendarEventDraft {
  final String title;
  final DateTime startsAt;
  final DateTime endsAt;
  final String location;
  final String description;
  final CalendarRepeat repeat;

  /// For [CalendarRepeat.weekdays]: 0 is Sunday. Sunday to Thursday when not given.
  final List<int>? repeatDays;

  const CalendarEventDraft({
    required this.title,
    required this.startsAt,
    required this.endsAt,
    this.location = '',
    this.description = '',
    this.repeat = CalendarRepeat.none,
    this.repeatDays,
  });

  Map<String, dynamic> toJson() => {
        'title': title.trim(),
        'startsAt': startsAt.toUtc().toIso8601String(),
        'endsAt': endsAt.toUtc().toIso8601String(),
        'location': location.trim(),
        'description': description.trim(),
        'repeat': repeat.name,
        if (repeat == CalendarRepeat.monthly) 'repeatAnchorDay': startsAt.day,
        if (repeat == CalendarRepeat.weekdays) 'repeatDays': repeatDays == null || repeatDays!.isEmpty ? const [0, 1, 2, 3, 4] : repeatDays,
      };
}

class CalendarApi {
  CalendarApi(this._dio, String apiUrl) : apiUrl = Uri.parse(apiUrl.endsWith('/') ? apiUrl.substring(0, apiUrl.length - 1) : apiUrl);

  final Dio _dio;
  final Uri apiUrl;

  /// An event id as a path segment. `@` stays as it is: occurrence ids carry it
  /// and it is allowed in a path, so the server reads the id unchanged.
  static String _segment(String id) => Uri.encodeComponent(id).replaceAll('%40', '@');

  Uri _url(String path, [Map<String, String>? query]) {
    final uri = Uri.parse('$apiUrl$path');
    return query == null || query.isEmpty ? uri : uri.replace(queryParameters: query);
  }

  static Options _json() => Options(
        contentType: Headers.jsonContentType,
        responseType: ResponseType.json,
        headers: {HttpHeaders.acceptHeader: 'application/json'},
      );

  Future<Map<String, dynamic>> _send(Future<Response<dynamic>> Function() call) async {
    try {
      final response = await call();
      final data = response.data;
      return data is Map ? Map<String, dynamic>.from(data) : <String, dynamic>{};
    } on DioException catch (error) {
      final data = error.response?.data;
      final message = data is Map && data['error'] is String ? data['error'] as String : null;
      throw CalendarException(error.response?.statusCode, message);
    }
  }

  /// Events that may happen between [start] and [end]; series come once, with their rule.
  Future<List<CalendarEvent>> events(DateTime start, DateTime end) async {
    final json = await _send(() => _dio.getUri(
          _url('/events', {'start': start.toUtc().toIso8601String(), 'end': end.toUtc().toIso8601String()}),
          options: _json(),
        ));
    return ((json['events'] as List?) ?? const [])
        .whereType<Map>()
        .map((event) => CalendarEvent.fromJson(Map<String, dynamic>.from(event)))
        .toList();
  }

  Future<void> create(CalendarEventDraft draft) =>
      _send(() => _dio.postUri(_url('/events'), data: draft.toJson(), options: _json()));

  /// Changes an event. [id] is the event id (the whole series) or an
  /// occurrence id (this occurrence and the ones after it).
  Future<void> update(String id, CalendarEventDraft draft) =>
      _send(() => _dio.patchUri(_url('/events/${_segment(id)}'), data: draft.toJson(), options: _json()));

  /// Deletes an event. [id] as in [update].
  Future<void> delete(String id) =>
      _send(() => _dio.deleteUri(_url('/events/${_segment(id)}'), data: const <String, dynamic>{}, options: _json()));

  /// Every occurrence between [start] and [end], soonest first.
  ///
  /// Series repeat in the phone's own time, as Mailflare repeats them in the
  /// event's: the same for Saudi Arabia, which has no daylight saving.
  static List<CalendarOccurrence> expand(List<CalendarEvent> events, DateTime start, DateTime end, {int max = 500}) {
    final result = <CalendarOccurrence>[];
    for (final event in events) {
      final duration = event.duration;
      if (event.repeat == CalendarRepeat.none) {
        if (event.startsAt.isBefore(end) && event.endsAt.isAfter(start)) {
          result.add(CalendarOccurrence(event, event.startsAt, event.endsAt));
        }
        continue;
      }
      final initial = _firstIndexNear(event, start.subtract(duration));
      for (var index = initial; index < initial + 1000 && result.length < max; index++) {
        final at = occurrenceStart(event, index);
        if (!at.isBefore(end)) break;
        if (event.repeatUntil != null && !at.isBefore(event.repeatUntil!)) break;
        final finish = at.add(duration);
        if (!finish.isAfter(start)) continue;
        if (event.excludedOccurrences.contains(at.millisecondsSinceEpoch)) continue;
        if (event.repeat == CalendarRepeat.weekdays && !event.repeatDays.contains(at.weekday % 7)) continue;
        result.add(CalendarOccurrence(event, at, finish));
      }
    }
    result.sort((a, b) => a.startsAt.compareTo(b.startsAt));
    return result.length > max ? result.sublist(0, max) : result;
  }

  /// An index a little before [target], so an old series is not walked from its first time.
  static int _firstIndexNear(CalendarEvent event, DateTime target) {
    final first = event.startsAt;
    if (!target.isAfter(first)) return 0;
    if (event.repeat == CalendarRepeat.monthly) {
      final months = (target.year - first.year) * 12 + target.month - first.month - 1;
      return months > 0 ? months : 0;
    }
    final step = event.repeat == CalendarRepeat.weekly ? 7 : 1;
    final index = target.difference(first).inDays ~/ step - 1;
    return index > 0 ? index : 0;
  }

  /// The [index]th start of a series, counted from its first.
  static DateTime occurrenceStart(CalendarEvent event, int index) {
    final first = event.startsAt;
    if (index == 0) return first;
    switch (event.repeat) {
      case CalendarRepeat.monthly:
        final day = event.repeatAnchorDay ?? first.day;
        final month = DateTime(first.year, first.month + index, 1);
        final lastDay = DateTime(month.year, month.month + 1, 0).day;
        return DateTime(month.year, month.month, day > lastDay ? lastDay : day, first.hour, first.minute, first.second);
      case CalendarRepeat.weekly:
        return DateTime(first.year, first.month, first.day + index * 7, first.hour, first.minute, first.second);
      default:
        return DateTime(first.year, first.month, first.day + index, first.hour, first.minute, first.second);
    }
  }
}
