import 'dart:async';

import 'package:flutter/material.dart';

import '../db/database.dart';
import '../models.dart';
import '../state.dart';
import 'common.dart';
import 'kit.dart';
import 'motion.dart';

class SchedulesPage extends StatefulWidget {
  const SchedulesPage({super.key});

  @override
  State<SchedulesPage> createState() => _SchedulesPageState();
}

class _SchedulesPageState extends State<SchedulesPage> {
  // ── Form ──
  final _form = GlobalKey<FormState>();
  int _formVersion = 0;
  int? _editingId;
  int? _subject, _teacher, _room, _section;
  String _days = 'Monday';
  String _start = '08:00';
  String _end = '09:00';
  late String _semester = app.term.semester;
  late String _year = app.term.schoolYear;

  List<Conflict> _conflicts = const [];
  int _check = 0;
  int _shake = 0;
  bool _saving = false;
  String? _savedMessage;

  // ── Table ──
  static const _perPage = 8;
  String _query = '';
  int? _fTeacher, _fRoom, _fSubject, _fSection;
  String? _fDay;
  int _page = 0;

  @override
  void initState() {
    super.initState();
    _takeDraft();
    app.addListener(_takeDraftLater);
  }

  @override
  void dispose() {
    app.removeListener(_takeDraftLater);
    super.dispose();
  }

  void _takeDraftLater() {
    if (app.draft == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(_takeDraft);
    });
  }

  /// Loads a class that another page asked to edit / pre-fill.
  void _takeDraft() {
    final d = app.draft;
    if (d == null) return;
    app.draft = null;
    _load(d, editing: d.id != null);
  }

  void _load(Schedule s, {required bool editing}) {
    _editingId = editing ? s.id : null;
    _subject = s.subjectId < 0 ? null : s.subjectId;
    _teacher = s.teacherId < 0 ? null : s.teacherId;
    _room = s.roomId < 0 ? null : s.roomId;
    _section = s.sectionId < 0 ? null : s.sectionId;
    _days = s.day;
    _start = s.start;
    _end = s.end;
    _semester = s.semester;
    _year = s.schoolYear;
    _savedMessage = null;
    _formVersion++;
    unawaited(_recheck());
  }

  void _clear() => setState(() {
    _editingId = null;
    _subject = _teacher = _room = _section = null;
    _days = 'Monday';
    _start = '08:00';
    _end = '09:00';
    _semester = app.term.semester;
    _year = app.term.schoolYear;
    _conflicts = const [];
    _savedMessage = null;
    _formVersion++;
  });

  /// One candidate class per selected day.
  List<Schedule> get _candidates {
    if (_subject == null ||
        _teacher == null ||
        _room == null ||
        _section == null) {
      return const [];
    }
    return [
      for (final day in kDayChoices[_days] ?? [_days])
        Schedule(
          id: _editingId,
          subjectId: _subject!,
          teacherId: _teacher!,
          roomId: _room!,
          sectionId: _section!,
          day: day,
          start: _start,
          end: _end,
          semester: _semester,
          schoolYear: _year,
        ),
    ];
  }

  /// Asks the database whether the current choices clash with anything.
  Future<void> _recheck() async {
    final ticket = ++_check;
    final found = <Conflict>[];
    for (final c in _candidates) {
      found.addAll(await app.db.conflictsFor(c));
    }
    if (mounted && ticket == _check) setState(() => _conflicts = found);
  }

  void _set(VoidCallback change) {
    setState(() {
      change();
      _savedMessage = null;
    });
    unawaited(_recheck());
  }

  Future<void> _validateAndSave() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    await _recheck();
    if (!mounted) return;
    if (_conflicts.isNotEmpty) {
      setState(() {
        _saving = false;
        _shake++;
      });
      showSnack(context, 'Resolve the conflict before saving.', error: true);
      return;
    }
    try {
      final list = _candidates;
      await app.run((db) => db.saveSchedules(list));
      if (!mounted) return;
      final term = Term(_semester, _year);
      final editing = _editingId != null;
      _clear();
      setState(() {
        _savedMessage = editing
            ? 'Schedule updated.'
            : 'Saved ${list.length} class${list.length == 1 ? '' : 'es'}'
                  '${term == app.term ? '' : ' to ${term.label}'}.';
      });
    } on ValidationException catch (e) {
      if (mounted) showSnack(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete(ScheduleView s) async {
    final ok = await confirmDialog(
      context,
      title: 'Delete schedule?',
      message:
          '${s.subjectCode} – ${s.subjectName}\n${s.sectionLabel} · ${s.day} ${s.timeRange}',
    );
    if (!ok) return;
    await app.run((db) => db.deleteSchedule(s.id));
    if (_editingId == s.id) _clear();
    if (mounted) showSnack(context, 'Schedule deleted.');
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 1250;
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final form = _formPanel();
        final right = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _banner(),
            const SizedBox(height: 16),
            if (wide)
              Expanded(child: _tablePanel())
            else
              SizedBox(height: 760, child: _tablePanel()),
          ],
        );
        return PageScaffold(
          title: 'Schedules',
          subtitle: 'Create class schedules — every class is checked for conflicts before saving.',
          child: wide
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      width: MediaQuery.sizeOf(context).width >= 1500
                          ? 380
                          : 330,
                      child: form,
                    ),
                    const SizedBox(width: 18),
                    Expanded(child: right),
                  ],
                )
              : ListView(
                  children: [
                    SizedBox(height: 900, child: form),
                    const SizedBox(height: 16),
                    right,
                  ],
                ),
        );
      },
    );
  }

  // ───────────────────────── Form panel ─────────────────────────

  Widget _formPanel() {
    final endSlots = kTimeSlots
        .where((t) => toMinutes(t) > toMinutes(_start))
        .toList();
    // Editing changes one saved class, so only single days are offered.
    final dayItems = _editingId == null ? kDayChoices.keys.toList() : kDays;
    final fields = <Widget>[
      const SizedBox(height: 14),
      dropdown<int>(
        key: const Key('f_subject'),
        label: 'Subject',
        value: _subject,
        items: [for (final s in app.subjects) (s.id!, '${s.code} – ${s.name}')],
        onChanged: (v) => _set(() => _subject = v),
      ),
      const SizedBox(height: 14),
      dropdown<int>(
        key: const Key('f_teacher'),
        label: 'Teacher',
        value: _teacher,
        items: [for (final t in app.teachers) (t.id!, t.displayName)],
        onChanged: (v) => _set(() => _teacher = v),
      ),
      const SizedBox(height: 14),
      dropdown<int>(
        key: const Key('f_room'),
        label: 'Room',
        value: _room,
        items: [
          for (final r in app.rooms)
            if (r.status != 'Maintenance' || r.id == _room)
              (r.id!, '${r.number} · ${r.location}'),
        ],
        onChanged: (v) => _set(() => _room = v),
      ),
      const SizedBox(height: 14),
      dropdown<int>(
        key: const Key('f_section'),
        label: 'Grade level / section',
        value: _section,
        items: [for (final s in app.sections) (s.id!, s.label)],
        onChanged: (v) => _set(() => _section = v),
      ),
      const SizedBox(height: 14),
      dropdown<String>(
        key: const Key('f_day'),
        label: 'Day(s)',
        value: dayItems.contains(_days) ? _days : dayItems.first,
        items: [
          for (final d in dayItems)
            (
              d,
              (kDayChoices[d]?.length ?? 1) > 1
                  ? '$d  (${kDayChoices[d]!.map(dayAbbr).join(', ')})'
                  : d,
            ),
        ],
        onChanged: (v) => _set(() => _days = v ?? _days),
      ),
      const SizedBox(height: 10),
      Row(
        children: [
          Expanded(
            child: dropdown<String>(
              key: const Key('f_start'),
              label: 'Start',
              value: _start,
              items: [
                for (final t in kTimeSlots.take(kTimeSlots.length - 1))
                  (t, formatTime(t)),
              ],
              onChanged: (v) => _set(() {
                _start = v ?? _start;
                if (toMinutes(_end) <= toMinutes(_start)) {
                  final i = kTimeSlots.indexOf(_start);
                  _end = kTimeSlots[(i + 2).clamp(0, kTimeSlots.length - 1)];
                }
              }),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: KeyedSubtree(
              key: ValueKey('end_after_$_start'),
              child: dropdown<String>(
                key: const Key('f_end'),
                label: 'End',
                value: endSlots.contains(_end) ? _end : endSlots.first,
                items: [for (final t in endSlots) (t, formatTime(t))],
                onChanged: (v) => _set(() => _end = v ?? _end),
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: 14),
      dropdown<String>(
        key: const Key('f_sem'),
        label: 'Semester',
        value: _semester,
        items: [for (final s in kSemesters) (s, s)],
        onChanged: (v) => _set(() => _semester = v ?? _semester),
      ),
      const SizedBox(height: 14),
      dropdown<String>(
        key: const Key('f_year'),
        label: 'School year',
        value: _year,
        items: [for (final y in kSchoolYears) (y, y)],
        onChanged: (v) => _set(() => _year = v ?? _year),
      ),
    ];

    return Panel(
      padding: const EdgeInsets.all(22),
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    _editingId == null
                        ? 'Create Class Schedule'
                        : 'Edit Class Schedule',
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                if (_editingId != null)
                  const Tag('Editing', color: AppColors.blush),
              ],
            ),
            const SizedBox(height: 6),
            Expanded(
              child: SingleChildScrollView(
                child: KeyedSubtree(
                  key: ValueKey(_formVersion),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final (i, f) in fields.indexed)
                        PopIn(
                          delay: PopIn.stagger(i, stepMs: 25),
                          from: const Offset(-14, 0),
                          child: f,
                        ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: BubbleButton(
                    key: const Key('form_save'),
                    label: _saving
                        ? 'Checking…'
                        : (_editingId == null
                              ? 'Validate & Save'
                              : 'Validate & Save'),
                    icon: Icons.verified_rounded,
                    onPressed: _saving ? null : _validateAndSave,
                  ),
                ),
                const SizedBox(width: 10),
                OutlinedButton(
                  key: const Key('form_clear'),
                  onPressed: _clear,
                  child: Text(_editingId == null ? 'Clear' : 'Cancel'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ───────────────────────── Validation banner ─────────────────────────

  Widget _banner() {
    final candidates = _candidates;
    final Widget child;
    if (_savedMessage != null) {
      child = _InfoBanner(
        key: const ValueKey('saved'),
        color: AppColors.success,
        leading: const DrawnCheck(size: 46),
        title: _savedMessage!,
        message: 'The schedule below has been updated.',
      );
    } else if (candidates.isEmpty) {
      child = const _InfoBanner(
        key: ValueKey('info'),
        color: AppColors.blush,
        leading: PulseRings(size: 46, color: AppColors.blush),
        title: 'Fill in the form',
        message: 'Teacher, room and section conflicts are checked automatically as you choose.',
      );
    } else if (_conflicts.isEmpty) {
      child = _InfoBanner(
        key: const ValueKey('no_conflicts'),
        color: AppColors.success,
        leading: const DrawnCheck(size: 46),
        title: 'No conflicts — this time slot is free.',
        message:
            'Ready to save ${candidates.length} class${candidates.length == 1 ? '' : 'es'}'
            ' (${candidates.map((c) => dayAbbr(c.day)).join(', ')}).',
      );
    } else {
      final kinds = _conflicts
          .map((c) => c.type.label.split(' ').first)
          .toSet()
          .join(', ');
      child = Shake(
        key: const ValueKey('has_conflicts'),
        trigger: _shake,
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.dangerSoft,
            borderRadius: BorderRadius.circular(26),
            border: Border.all(
              color: AppColors.danger.withValues(alpha: 0.55),
              width: 1.4,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Heartbeat(
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: const BoxDecoration(
                    color: AppColors.danger,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.priority_high_rounded,
                    color: AppColors.charcoal,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'CONFLICT DETECTED',
                      style: TextStyle(
                        color: AppColors.danger,
                        fontWeight: FontWeight.w800,
                        fontSize: 18,
                        letterSpacing: 0.5,
                      ),
                    ),
                    Text(
                      '$kinds conflict prevents saving this schedule.',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 6),
                    for (final c in _conflicts.take(4))
                      Padding(
                        padding: const EdgeInsets.only(top: 3),
                        child: Text(
                          '•  ${c.sharedWith} already has ${c.b.subjectCode} '
                          '(${c.b.sectionLabel}, Room ${c.b.roomNumber}) on '
                          '${dayAbbr(c.b.day)} ${c.b.timeRange}',
                          style: const TextStyle(fontSize: 13),
                        ),
                      ),
                    if (_conflicts.length > 4)
                      Text(
                        '…and ${_conflicts.length - 4} more',
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.muted,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              const Icon(
                Icons.event_busy_rounded,
                size: 54,
                color: AppColors.danger,
              ),
            ],
          ),
        ),
      );
    }
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 380),
      transitionBuilder: (c, a) => FadeTransition(
        opacity: a,
        child: ScaleTransition(
          scale: Tween(
            begin: 0.94,
            end: 1.0,
          ).animate(CurvedAnimation(parent: a, curve: Curves.easeOutBack)),
          child: c,
        ),
      ),
      child: child,
    );
  }

  // ───────────────────────── Existing schedules ─────────────────────────

  Widget _tablePanel() {
    final q = _query.toLowerCase();
    final rows = app.schedules
        .where(
          (s) =>
              (q.isEmpty || s.searchText.contains(q)) &&
              (_fTeacher == null || s.teacherId == _fTeacher) &&
              (_fRoom == null || s.roomId == _fRoom) &&
              (_fSubject == null || s.subjectId == _fSubject) &&
              (_fSection == null || s.sectionId == _fSection) &&
              (_fDay == null || s.day == _fDay),
        )
        .toList();
    final pages = (rows.length / _perPage).ceil();
    final page = _page.clamp(0, pages == 0 ? 0 : pages - 1);
    final shown = rows.skip(page * _perPage).take(_perPage).toList();
    final clashing = {for (final c in _conflicts) c.b.id};
    final filtered =
        _query.isNotEmpty ||
        _fTeacher != null ||
        _fRoom != null ||
        _fSubject != null ||
        _fSection != null ||
        _fDay != null;

    void reset(VoidCallback f) => setState(() {
      f();
      _page = 0;
    });

    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Existing Schedule',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
              ),
              Tag(app.term.label, color: AppColors.blush),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              SearchBox(
                key: const Key('schedule_search'),
                hint: 'Search code, subject, teacher…',
                width: 230,
                onChanged: (v) => reset(() => _query = v),
              ),
              FilterBox<int>(
                label: 'Teacher',
                allLabel: 'All teachers',
                value: _fTeacher,
                width: 180,
                items: [for (final t in app.teachers) (t.id!, t.displayName)],
                onChanged: (v) => reset(() => _fTeacher = v),
              ),
              FilterBox<int>(
                label: 'Room',
                allLabel: 'All rooms',
                value: _fRoom,
                width: 130,
                items: [for (final r in app.rooms) (r.id!, r.number)],
                onChanged: (v) => reset(() => _fRoom = v),
              ),
              FilterBox<int>(
                label: 'Subject',
                allLabel: 'All subjects',
                value: _fSubject,
                width: 140,
                items: [for (final s in app.subjects) (s.id!, s.code)],
                onChanged: (v) => reset(() => _fSubject = v),
              ),
              FilterBox<int>(
                label: 'Section',
                allLabel: 'All sections',
                value: _fSection,
                width: 180,
                items: [for (final s in app.sections) (s.id!, s.label)],
                onChanged: (v) => reset(() => _fSection = v),
              ),
              FilterBox<String>(
                label: 'Day',
                allLabel: 'All days',
                value: _fDay,
                width: 130,
                items: [for (final d in kDays) (d, d)],
                onChanged: (v) => reset(() => _fDay = v),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            filtered
                ? 'Showing ${rows.length} of ${app.schedules.length} schedules'
                : 'All ${rows.length} schedules this term',
            style: const TextStyle(color: AppColors.muted, fontSize: 12.5),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: SingleChildScrollView(
              child: BubbleTable(
                minWidth: 600,
                pageKey:
                    '$page$_query$_fTeacher$_fRoom$_fSubject$_fSection$_fDay',
                columns: const [
                  Col('Subject', flex: 4),
                  Col('Teacher', flex: 4),
                  Col('Room', flex: 2),
                  Col('Section', flex: 4),
                  Col('Day / Time', flex: 4),
                  Col('Actions', flex: 3),
                ],
                empty: const EmptyState(
                  icon: Icons.event_busy_rounded,
                  title: 'No schedules found',
                  message: 'Try another search or clear the filters.',
                ),
                rows: [
                  for (final s in shown)
                    Row2(
                      key: ValueKey('sched_${s.id}'),
                      tint: clashing.contains(s.id)
                          ? AppColors.coral.withValues(alpha: 0.2)
                          : app.conflictedIds.contains(s.id)
                          ? AppColors.dangerSoft
                          : (_editingId == s.id
                                ? AppColors.blush.withValues(alpha: 0.1)
                                : null),
                      _cells(s),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Validation checks every teacher, room and section for overlapping times on the same day and term.',
            style: TextStyle(color: AppColors.muted, fontSize: 11.5),
          ),
          const SizedBox(height: 8),
          Pager(
            page: page,
            perPage: _perPage,
            total: rows.length,
            noun: 'schedules',
            onPage: (p) => setState(() => _page = p),
          ),
        ],
      ),
    );
  }

  List<Widget> _cells(ScheduleView s) {
    final types = app.conflictsOf(s.id);
    return [
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Flexible(
                child: Tag(s.subjectCode, color: subjectColor(s.subjectCode)),
              ),
              if (types.isNotEmpty) ...[
                const SizedBox(width: 6),
                Tooltip(
                  message: types.map((t) => t.label).toSet().join('\n'),
                  child: const Heartbeat(
                    child: Icon(
                      Icons.warning_rounded,
                      color: AppColors.danger,
                      size: 18,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 3),
          Text(
            s.subjectName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: AppColors.muted, fontSize: 11.5),
          ),
        ],
      ),
      Text(
        s.teacherName,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 13),
      ),
      Text(
        s.roomNumber,
        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
      ),
      Text(
        s.sectionLabel,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 13),
      ),
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            s.day,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
          ),
          Text(
            s.timeRange,
            style: const TextStyle(color: AppColors.muted, fontSize: 11.5),
          ),
        ],
      ),
      Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SquareIconButton(
            key: Key('edit_sched_${s.id}'),
            icon: Icons.edit_rounded,
            tooltip: 'Edit',
            onTap: () => setState(() => _load(s.schedule, editing: true)),
          ),
          SquareIconButton(
            icon: Icons.delete_rounded,
            tooltip: 'Delete',
            color: AppColors.danger,
            onTap: () => _delete(s),
          ),
        ],
      ),
    ];
  }
}

class _InfoBanner extends StatelessWidget {
  const _InfoBanner({
    super.key,
    required this.color,
    required this.leading,
    required this.title,
    required this.message,
  });
  final Color color;
  final Widget leading;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          leading,
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
                Text(
                  message,
                  style: const TextStyle(color: AppColors.ink, fontSize: 13),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
