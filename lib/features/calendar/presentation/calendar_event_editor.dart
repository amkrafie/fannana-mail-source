import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:tmail_ui_user/features/calendar/data/calendar_api.dart';
import 'package:tmail_ui_user/main/localizations/app_localizations.dart';

/// Fannana: creating or changing a calendar event. Pops `true` once saved.
class CalendarEventEditor extends StatefulWidget {
  const CalendarEventEditor({super.key, required this.title, required this.initial, required this.onSave});

  final String title;
  final CalendarEventDraft initial;
  final Future<void> Function(CalendarEventDraft draft) onSave;

  static Future<bool?> open(
    BuildContext context, {
    required String title,
    required CalendarEventDraft initial,
    required Future<void> Function(CalendarEventDraft draft) onSave,
  }) =>
      Navigator.of(context).push<bool>(MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => CalendarEventEditor(title: title, initial: initial, onSave: onSave),
      ));

  @override
  State<CalendarEventEditor> createState() => _CalendarEventEditorState();
}

class _CalendarEventEditorState extends State<CalendarEventEditor> {
  late final TextEditingController _title = TextEditingController(text: widget.initial.title);
  late final TextEditingController _location = TextEditingController(text: widget.initial.location);
  late final TextEditingController _notes = TextEditingController(text: widget.initial.description);
  late DateTime _day = DateTime(widget.initial.startsAt.year, widget.initial.startsAt.month, widget.initial.startsAt.day);
  late TimeOfDay _start = TimeOfDay.fromDateTime(widget.initial.startsAt);
  late TimeOfDay _end = TimeOfDay.fromDateTime(widget.initial.endsAt);
  late CalendarRepeat _repeat = widget.initial.repeat;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _title.dispose();
    _location.dispose();
    _notes.dispose();
    super.dispose();
  }

  DateTime _at(TimeOfDay time) => DateTime(_day.year, _day.month, _day.day, time.hour, time.minute);

  Future<void> _pickDay() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _day,
      firstDate: DateTime(_day.year - 5),
      lastDate: DateTime(_day.year + 5),
    );
    if (picked != null) setState(() => _day = picked);
  }

  Future<void> _pickTime({required bool start}) async {
    final picked = await showTimePicker(context: context, initialTime: start ? _start : _end);
    if (picked == null) return;
    setState(() {
      if (start) {
        // Moving the start keeps the length of the event.
        final length = _at(_end).difference(_at(_start));
        _start = picked;
        _end = TimeOfDay.fromDateTime(_at(picked).add(length.isNegative ? const Duration(hours: 1) : length));
      } else {
        _end = picked;
      }
    });
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final title = _title.text.trim();
    final startsAt = _at(_start);
    final endsAt = _at(_end);
    if (title.isEmpty) return setState(() => _error = l10n.calendarTitleRequired);
    if (!endsAt.isAfter(startsAt)) return setState(() => _error = l10n.calendarEndBeforeStart);
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.onSave(CalendarEventDraft(
        title: title,
        startsAt: startsAt,
        endsAt: endsAt,
        location: _location.text,
        description: _notes.text,
        repeat: _repeat,
        repeatDays: widget.initial.repeatDays,
      ));
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = error is CalendarException && (error.message?.isNotEmpty ?? false) ? error.message : l10n.calendarActionFailed;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final time = DateFormat.jm(locale);
    final repeats = {
      CalendarRepeat.none: l10n.calendarRepeatNone,
      CalendarRepeat.daily: l10n.calendarRepeatDaily,
      CalendarRepeat.weekdays: l10n.calendarRepeatWeekdays,
      CalendarRepeat.weekly: l10n.calendarRepeatWeekly,
      CalendarRepeat.monthly: l10n.calendarRepeatMonthly,
    };
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          TextButton(onPressed: _saving ? null : _save, child: Text(l10n.save)),
        ],
      ),
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.all(16), children: [
          if (_saving) const LinearProgressIndicator(),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ),
          TextField(
            controller: _title,
            autofocus: widget.initial.title.isEmpty,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(labelText: l10n.calendarEventTitle),
          ),
          const SizedBox(height: 8),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.event_outlined),
            title: Text(l10n.calendarDate),
            trailing: Text(DateFormat.yMMMEd(locale).format(_day)),
            onTap: _pickDay,
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.schedule),
            title: Text(l10n.calendarStarts),
            trailing: Text(time.format(_at(_start))),
            onTap: () => _pickTime(start: true),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.schedule_outlined),
            title: Text(l10n.calendarEnds),
            trailing: Text(time.format(_at(_end))),
            onTap: () => _pickTime(start: false),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<CalendarRepeat>(
            initialValue: _repeat,
            decoration: InputDecoration(labelText: l10n.calendarRepeat),
            items: [for (final entry in repeats.entries) DropdownMenuItem(value: entry.key, child: Text(entry.value))],
            onChanged: (value) => setState(() => _repeat = value ?? CalendarRepeat.none),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _location,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(labelText: l10n.calendarLocation, prefixIcon: const Icon(Icons.place_outlined)),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _notes,
            minLines: 3,
            maxLines: 8,
            decoration: InputDecoration(labelText: l10n.calendarNotes, alignLabelWithHint: true),
          ),
        ]),
      ),
    );
  }
}
