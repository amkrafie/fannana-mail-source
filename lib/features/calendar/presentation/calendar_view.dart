import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:tmail_ui_user/features/calendar/data/calendar_api.dart';
import 'package:tmail_ui_user/features/calendar/presentation/calendar_event_editor.dart';
import 'package:tmail_ui_user/main/localizations/app_localizations.dart';

/// Fannana: the artist's Mailflare calendar, as a list of days.
///
/// Opened from the mailbox menu when the server lists Calendar in the JMAP
/// session (`CalendarCapability`). Shows two weeks at a time; repeating
/// events are expanded on the phone, as Mailflare sends each series once.
class CalendarView extends StatefulWidget {
  const CalendarView({super.key, required this.api, this.now});

  final CalendarApi api;

  /// For tests: the moment the calendar opens on.
  final DateTime? now;

  static const days = 14;

  static Future<void> open(BuildContext context, CalendarApi api) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => CalendarView(api: api)));

  @override
  State<CalendarView> createState() => _CalendarViewState();
}

class _CalendarViewState extends State<CalendarView> {
  late DateTime _from;
  List<CalendarOccurrence>? _occurrences;
  bool _loading = true;
  bool _failed = false;

  DateTime get _today {
    final now = widget.now ?? DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  DateTime get _to => DateTime(_from.year, _from.month, _from.day + CalendarView.days);

  @override
  void initState() {
    super.initState();
    _from = _today;
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _failed = false;
    });
    final from = _from;
    final to = _to;
    try {
      final events = await widget.api.events(from, to);
      if (!mounted || from != _from) return;
      setState(() {
        _occurrences = CalendarApi.expand(events, from, to);
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _failed = true;
      });
    }
  }

  void _move(int days) {
    setState(() {
      _from = DateTime(_from.year, _from.month, _from.day + days);
      _occurrences = null;
    });
    _load();
  }

  void _toast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  String _errorText(Object error) {
    final l10n = AppLocalizations.of(context);
    if (error is CalendarException && error.message != null && error.message!.isNotEmpty) return error.message!;
    return l10n.calendarActionFailed;
  }

  Future<void> _create() async {
    final now = DateTime.now();
    final base = _from == _today ? now : DateTime(_from.year, _from.month, _from.day, 10);
    final start = DateTime(base.year, base.month, base.day, base.hour + (_from == _today ? 1 : 0));
    final l10n = AppLocalizations.of(context);
    final saved = await CalendarEventEditor.open(
      context,
      title: l10n.calendarNewEvent,
      initial: CalendarEventDraft(title: '', startsAt: start, endsAt: start.add(const Duration(hours: 1))),
      onSave: widget.api.create,
    );
    if (saved == true) {
      _toast(l10n.calendarSaved);
      await _load();
    }
  }

  /// For a repeating event, asks which of its occurrences: null when cancelled.
  Future<String?> _whichId(CalendarOccurrence occurrence, String question) async {
    if (!occurrence.isRepeating) return occurrence.id;
    final l10n = AppLocalizations.of(context);
    return showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(title: Text(question, style: Theme.of(context).textTheme.titleSmall)),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.east),
            title: Text(l10n.calendarThisAndFollowing),
            onTap: () => Navigator.of(context).pop(occurrence.id),
          ),
          ListTile(
            leading: const Icon(Icons.repeat),
            title: Text(l10n.calendarAllOccurrences),
            onTap: () => Navigator.of(context).pop(occurrence.event.id),
          ),
        ]),
      ),
    );
  }

  Future<void> _edit(CalendarOccurrence occurrence) async {
    final l10n = AppLocalizations.of(context);
    final id = await _whichId(occurrence, l10n.calendarEditWhich);
    if (id == null || !mounted) return;
    // A whole series keeps its first date; from an occurrence, it starts there.
    final wholeSeries = id == occurrence.event.id;
    final start = wholeSeries ? occurrence.event.startsAt : occurrence.startsAt;
    final event = occurrence.event;
    final saved = await CalendarEventEditor.open(
      context,
      title: l10n.calendarEditEvent,
      initial: CalendarEventDraft(
        title: event.title,
        startsAt: start,
        endsAt: start.add(event.duration),
        location: event.location,
        description: event.description,
        repeat: event.repeat,
        repeatDays: event.repeatDays,
      ),
      onSave: (draft) => widget.api.update(id, draft),
    );
    if (saved == true) {
      _toast(l10n.calendarSaved);
      await _load();
    }
  }

  Future<void> _delete(CalendarOccurrence occurrence) async {
    final l10n = AppLocalizations.of(context);
    String? id;
    if (occurrence.isRepeating) {
      id = await _whichId(occurrence, l10n.calendarDeleteWhich);
    } else {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          content: Text(l10n.calendarConfirmDelete(occurrence.event.title)),
          actions: [
            TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l10n.cancel)),
            FilledButton(onPressed: () => Navigator.of(context).pop(true), child: Text(l10n.delete)),
          ],
        ),
      );
      if (confirmed == true) id = occurrence.id;
    }
    if (id == null) return;
    try {
      await widget.api.delete(id);
      _toast(l10n.calendarDeleted);
    } catch (error) {
      _toast(_errorText(error));
    }
    await _load();
  }

  void _showDetails(CalendarOccurrence occurrence) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final event = occurrence.event;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(event.title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Text('${DateFormat.MMMMEEEEd(locale).format(occurrence.startsAt)} · ${_timeRange(occurrence, locale)}'),
            if (occurrence.isRepeating) ...[
              const SizedBox(height: 4),
              Row(children: [const Icon(Icons.repeat, size: 16), const SizedBox(width: 6), Text(_repeatLabel(l10n, event.repeat))]),
            ],
            if (event.location.isNotEmpty) ...[
              const SizedBox(height: 8),
              Row(children: [const Icon(Icons.place_outlined, size: 18), const SizedBox(width: 6), Expanded(child: Text(event.location))]),
            ],
            if (event.description.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(event.description),
            ],
            const SizedBox(height: 16),
            Row(children: [
              Expanded(
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.delete_outline),
                  label: Text(l10n.delete),
                  onPressed: () {
                    Navigator.of(context).pop();
                    _delete(occurrence);
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.icon(
                  icon: const Icon(Icons.edit_outlined),
                  label: Text(l10n.calendarEditEvent),
                  onPressed: () {
                    Navigator.of(context).pop();
                    _edit(occurrence);
                  },
                ),
              ),
            ]),
          ]),
        ),
      ),
    );
  }

  static String _timeRange(CalendarOccurrence occurrence, String locale) {
    final format = DateFormat.jm(locale);
    return '${format.format(occurrence.startsAt)} – ${format.format(occurrence.endsAt)}';
  }

  static String _repeatLabel(AppLocalizations l10n, CalendarRepeat repeat) => switch (repeat) {
        CalendarRepeat.daily => l10n.calendarRepeatDaily,
        CalendarRepeat.weekly => l10n.calendarRepeatWeekly,
        CalendarRepeat.monthly => l10n.calendarRepeatMonthly,
        CalendarRepeat.weekdays => l10n.calendarRepeatWeekdays,
        CalendarRepeat.none => l10n.calendarRepeatNone,
      };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final last = DateTime(_to.year, _to.month, _to.day - 1);
    final range = '${DateFormat.MMMd(locale).format(_from)} – ${DateFormat.MMMd(locale).format(last)}';
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.calendar),
        actions: [
          if (_from != _today) TextButton(onPressed: () => _move(_today.difference(_from).inDays), child: Text(l10n.calendarToday)),
        ],
      ),
      floatingActionButton: FloatingActionButton(onPressed: _create, tooltip: l10n.calendarNewEvent, child: const Icon(Icons.add)),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
          child: Row(children: [
            IconButton(
              tooltip: l10n.calendarEarlier,
              icon: const Icon(Icons.chevron_left),
              onPressed: () => _move(-CalendarView.days),
            ),
            Expanded(child: Text(range, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleSmall)),
            IconButton(
              tooltip: l10n.calendarLater,
              icon: const Icon(Icons.chevron_right),
              onPressed: () => _move(CalendarView.days),
            ),
          ]),
        ),
        if (_loading && _occurrences != null) const LinearProgressIndicator(),
        Expanded(child: RefreshIndicator(onRefresh: _load, child: _body(context, locale))),
      ]),
    );
  }

  Widget _body(BuildContext context, String locale) {
    final l10n = AppLocalizations.of(context);
    final occurrences = _occurrences;
    if (_loading && occurrences == null) return const Center(child: CircularProgressIndicator());
    if (_failed && occurrences == null) {
      return ListView(children: [
        const SizedBox(height: 120),
        Center(child: Text(l10n.calendarLoadFailed)),
        const SizedBox(height: 12),
        Center(child: OutlinedButton(onPressed: _load, child: Text(l10n.tryAgain))),
      ]);
    }
    if (occurrences == null || occurrences.isEmpty) {
      return ListView(children: [
        const SizedBox(height: 120),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 32), child: Text(l10n.calendarEmpty, textAlign: TextAlign.center)),
      ]);
    }
    final rows = <Widget>[];
    DateTime? day;
    for (final occurrence in occurrences) {
      final start = occurrence.startsAt;
      final thisDay = DateTime(start.year, start.month, start.day);
      if (day != thisDay) {
        day = thisDay;
        final isToday = thisDay == _today;
        rows.add(Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 4),
          child: Text(
            isToday ? '${l10n.calendarToday} · ${DateFormat.MMMMEEEEd(locale).format(thisDay)}' : DateFormat.MMMMEEEEd(locale).format(thisDay),
            style: Theme.of(context).textTheme.titleSmall?.copyWith(color: isToday ? Theme.of(context).colorScheme.primary : null),
          ),
        ));
      }
      rows.add(ListTile(
        leading: Container(width: 4, height: 36, decoration: BoxDecoration(color: _color(context, occurrence.event.color), borderRadius: BorderRadius.circular(2))),
        title: Text(occurrence.event.title, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text(
          [_timeRange(occurrence, locale), if (occurrence.event.location.isNotEmpty) occurrence.event.location].join(' · '),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: occurrence.isRepeating ? const Icon(Icons.repeat, size: 18) : null,
        onTap: () => _showDetails(occurrence),
      ));
    }
    return ListView(padding: const EdgeInsets.only(bottom: 88), children: rows);
  }

  static Color _color(BuildContext context, String name) => switch (name) {
        'red' => Colors.red,
        'orange' => Colors.orange,
        'yellow' => Colors.amber,
        'green' => Colors.green,
        'purple' => Colors.purple,
        'pink' => Colors.pink,
        'gray' || 'grey' => Colors.grey,
        _ => Theme.of(context).colorScheme.primary,
      };
}
