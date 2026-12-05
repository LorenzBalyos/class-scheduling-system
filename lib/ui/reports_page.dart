import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import '../models.dart';
import '../reports/pdf_report.dart';
import '../state.dart';
import 'common.dart';
import 'kit.dart';
import 'motion.dart';
import 'timetable.dart';

enum ReportKind {
  classSchedule(
    'Class Schedule Report',
    'Every class with subject, teacher, room, section, day and time.',
    Icons.calendar_view_week_rounded,
    AppColors.coral,
  ),
  instructorLoad(
    'Instructor Load Report',
    'Teaching load in units and hours for each instructor.',
    Icons.face_rounded,
    AppColors.blush,
  ),
  roomUtilization(
    'Room Utilization Report',
    'How much each room is booked across the week.',
    Icons.meeting_room_rounded,
    Color(0xFFFFB38A),
  ),
  sectionSchedule(
    'Section Schedule Report',
    'Weekly timetable and load of each grade level / section.',
    Icons.groups_rounded,
    Color(0xFF8FD3C0),
  );

  const ReportKind(this.label, this.description, this.icon, this.color);
  final String label;
  final String description;
  final IconData icon;
  final Color color;
}

/// Prints every class of the active term (the master schedule).
Future<void> printMasterSchedule() => Printing.layoutPdf(
  name: 'Master Class Schedule',
  onLayout: (_) => buildReportPdf(
    'Master Class Schedule',
    [ReportData(null, null, null).section(ReportKind.classSchedule)],
    conflicted: app.conflictedIds,
    term: app.term.label,
  ),
);

/// Report figures and tables for the current filters.
class ReportData {
  ReportData(this.teacherId, this.roomId, this.sectionId);
  final int? teacherId, roomId, sectionId;

  late final List<ScheduleView> classes = app.schedules
      .where(
        (s) =>
            (teacherId == null || s.teacherId == teacherId) &&
            (roomId == null || s.roomId == roomId) &&
            (sectionId == null || s.sectionId == sectionId),
      )
      .toList();

  bool get filtered => teacherId != null || roomId != null || sectionId != null;

  String get filterText {
    final parts = [
      for (final t in app.teachers)
        if (t.id == teacherId) t.displayName,
      for (final r in app.rooms)
        if (r.id == roomId) 'Room ${r.number}',
      for (final s in app.sections)
        if (s.id == sectionId) s.label,
    ];
    return parts.isEmpty
        ? 'All instructors, rooms and sections'
        : parts.join(' · ');
  }

  /// Teachers / rooms / sections the report covers: the one picked, or
  /// those that appear in the filtered classes.
  List<Teacher> get teachers => [
    for (final t in app.teachers)
      if (teacherId != null
          ? t.id == teacherId
          : (!filtered || classes.any((c) => c.teacherId == t.id)))
        t,
  ];
  List<Room> get rooms => [
    for (final r in app.rooms)
      if (roomId != null
          ? r.id == roomId
          : (!filtered || classes.any((c) => c.roomId == r.id)))
        r,
  ];
  List<Section> get sections => [
    for (final s in app.sections)
      if (sectionId != null
          ? s.id == sectionId
          : (!filtered || classes.any((c) => c.sectionId == s.id)))
        s,
  ];

  static double hoursOf(Iterable<ScheduleView> list) =>
      list.fold(0, (s, c) => s + c.minutes) / 60;
  static String hrs(double h) =>
      h == h.roundToDouble() ? h.toStringAsFixed(0) : h.toStringAsFixed(1);

  /// Whether the report is about one teacher / room / section, so it also
  /// gets a weekly timetable.
  bool single(ReportKind k) => switch (k) {
    ReportKind.classSchedule => filtered,
    ReportKind.instructorLoad => teacherId != null,
    ReportKind.roomUtilization => roomId != null,
    ReportKind.sectionSchedule => sectionId != null,
  };

  /// The three headline figures shown on each card.
  List<(String, String)> metrics(ReportKind k) {
    switch (k) {
      case ReportKind.classSchedule:
        return [
          ('Total classes', '${classes.length}'),
          ('Sections', '${classes.map((c) => c.sectionId).toSet().length}'),
          ('Class hours', '${hrs(hoursOf(classes))} hrs'),
        ];
      case ReportKind.instructorLoad:
        final ts = teachers;
        final total = ts.fold(0, (s, t) => s + app.unitsOf(t.id!));
        return [
          ('Total instructors', '${ts.length}'),
          (
            'Avg load',
            '${ts.isEmpty ? 0 : (total / ts.length).toStringAsFixed(1)} units',
          ),
          ('Assigned units', '$total'),
        ];
      case ReportKind.roomUtilization:
        final usable = rooms.where((r) => r.status != 'Maintenance').toList();
        final booked = usable.fold(0.0, (s, r) => s + app.roomHours(r.id!));
        final rate = usable.isEmpty
            ? 0
            : booked / (usable.length * AppState.weeklyCapacityHours);
        return [
          ('Total rooms', '${rooms.length}'),
          ('Utilization rate', '${(rate * 100).round()}%'),
          ('Peak usage', app.peakUsage),
        ];
      case ReportKind.sectionSchedule:
        final ss = sections;
        final blocks = {for (final c in classes) '${c.day} ${c.start}'}.length;
        return [
          ('Total sections', '${ss.length}'),
          ('Enrolled students', '${ss.fold(0, (s, x) => s + x.students)}'),
          ('Weekly time blocks', '$blocks'),
        ];
    }
  }

  /// Summary table (headers, rows) for the preview and the PDF.
  (List<String>, List<List<String>>) summary(ReportKind k) {
    switch (k) {
      case ReportKind.classSchedule:
        return (const [], const []);
      case ReportKind.instructorLoad:
        return (
          const [
            'Instructor',
            'Department',
            'Classes',
            'Units',
            'Hours / week',
            'Days',
          ],
          [
            for (final t in teachers)
              [
                t.displayName,
                t.department.isEmpty ? '—' : t.department,
                '${app.classesOfTeacher(t.id!).length}',
                '${app.unitsOf(t.id!)}',
                hrs(app.hoursOfTeacher(t.id!)),
                app.scheduleSummary(app.classesOfTeacher(t.id!))?.$1 ?? '—',
              ],
          ],
        );
      case ReportKind.roomUtilization:
        return (
          const [
            'Room',
            'Location',
            'Type',
            'Capacity',
            'Status',
            'Booked hrs',
            'Utilization',
          ],
          [
            for (final r in rooms)
              [
                r.number,
                r.location,
                r.type,
                '${r.capacity}',
                r.status,
                hrs(app.roomHours(r.id!)),
                r.status == 'Maintenance'
                    ? '—'
                    : '${(app.roomHours(r.id!) / AppState.weeklyCapacityHours * 100).round()}%',
              ],
          ],
        );
      case ReportKind.sectionSchedule:
        return (
          const [
            'Section',
            'Adviser',
            'Students',
            'Classes',
            'Hours / week',
            'Units',
          ],
          [for (final s in sections) _sectionRow(s)],
        );
    }
  }

  List<String> _sectionRow(Section s) {
    final mine = app.schedules.where((c) => c.sectionId == s.id).toList();
    final units = {for (final c in mine) c.subjectId: c.units}.values
        .fold(0, (a, b) => a + b);
    return [
      s.label,
      s.adviser.isEmpty ? '—' : s.adviser,
      '${s.students}',
      '${mine.length}',
      hrs(hoursOf(mine)),
      '$units',
    ];
  }

  PdfSection section(ReportKind k) {
    final (headers, rows) = summary(k);
    final one = single(k);
    final listed = k == ReportKind.classSchedule || one;
    return PdfSection(
      title: k.label,
      subtitle: filterText,
      metrics: metrics(k),
      summaryHeaders: headers,
      summaryRows: rows,
      classes: listed ? classes : const [],
      withGrid: one,
      withClassList: listed,
    );
  }
}

class ReportsPage extends StatefulWidget {
  const ReportsPage({super.key});

  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage> {
  ReportKind _kind = ReportKind.classSchedule;
  int? _teacher, _room, _section;
  bool _busy = false;

  ReportData get _data => ReportData(_teacher, _room, _section);

  Future<Uint8List> _pdf(List<ReportKind> kinds) {
    final r = _data;
    return buildReportPdf(
      kinds.length == 1 ? kinds.first.label : 'Class Scheduling Reports',
      [for (final k in kinds) r.section(k)],
      conflicted: app.conflictedIds,
      term: app.term.label,
    );
  }

  String _fileName(String title) =>
      '${title.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_')}_${app.term.schoolYear}.pdf';

  Future<void> _job(Future<void> Function() job) async {
    setState(() => _busy = true);
    try {
      await job();
    } catch (e) {
      if (mounted) {
        showSnack(context, 'Could not create the PDF: $e', error: true);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _print() => _job(
    () => Printing.layoutPdf(name: _kind.label, onLayout: (_) => _pdf([_kind])),
  );

  Future<void> _export(List<ReportKind> kinds) => _job(() async {
    final bytes = await _pdf(kinds);
    await Printing.sharePdf(
      bytes: bytes,
      filename: _fileName(
        kinds.length == 1 ? kinds.first.label : 'all_reports',
      ),
    );
  });

  void _preview(ReportKind k) {
    showBubbleDialog(
      context,
      (context) => Dialog(
        insetPadding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1000, maxHeight: 820),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              children: [
                Row(
                  children: [
                    Icon(k.icon, color: k.color),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        k.label,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: PdfPreview(
                      build: (_) => _pdf([k]),
                      canChangeOrientation: false,
                      canChangePageFormat: false,
                      canDebug: false,
                      pdfFileName: _fileName(k.label),
                      loadingWidget: const PulseRings(size: 80),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final r = _data;
        return PageScaffold(
          title: 'Reports',
          subtitle: 'Generate, preview, print and export schedule reports.',
          child: ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              PopIn(child: _filters()),
              const SizedBox(height: 18),
              LayoutBuilder(
                builder: (context, c) {
                  final cols = c.maxWidth >= 960
                      ? 4
                      : (c.maxWidth >= 520 ? 2 : 1);
                  final w = (c.maxWidth - (cols - 1) * 16) / cols;
                  return Wrap(
                    spacing: 16,
                    runSpacing: 16,
                    children: [
                      for (final (i, k) in ReportKind.values.indexed)
                        PopIn(
                          delay: PopIn.stagger(i + 1, stepMs: 90),
                          child: SizedBox(
                            width: w,
                            child: _ReportCard(
                              kind: k,
                              metrics: r.metrics(k),
                              selected: k == _kind,
                              onSelect: () => setState(() => _kind = k),
                              onPreview: () => _preview(k),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 18),
              PopIn(
                delay: const Duration(milliseconds: 450),
                child: _actions(),
              ),
              const SizedBox(height: 18),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 450),
                transitionBuilder: (child, a) => FadeTransition(
                  opacity: a,
                  child: SlideTransition(
                    position:
                        Tween(
                          begin: const Offset(0, 0.04),
                          end: Offset.zero,
                        ).animate(
                          CurvedAnimation(
                            parent: a,
                            curve: Curves.easeOutCubic,
                          ),
                        ),
                    child: child,
                  ),
                ),
                layoutBuilder: (current, previous) => Stack(
                  alignment: Alignment.topCenter,
                  children: [...previous, ?current],
                ),
                child: KeyedSubtree(
                  key: ValueKey(
                    '$_kind$_teacher$_room$_section${app.term.label}',
                  ),
                  child: _inAppPreview(r),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _filters() {
    return Panel(
      padding: const EdgeInsets.all(18),
      child: Wrap(
        spacing: 12,
        runSpacing: 12,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          const Padding(
            padding: EdgeInsets.only(right: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.tune_rounded, color: AppColors.coral),
                SizedBox(width: 8),
                Text(
                  'Report Filters',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                ),
              ],
            ),
          ),
          SizedBox(
            width: 290,
            child: DropdownButtonFormField<Term>(
              key: ValueKey('report_term_${app.term.label}'),
              initialValue: app.term,
              isExpanded: true,
              borderRadius: BorderRadius.circular(18),
              decoration: const InputDecoration(
                labelText: 'School Year / Term',
                isDense: true,
              ),
              items: [
                for (final t in Term.all)
                  DropdownMenuItem(value: t, child: Text(t.label)),
              ],
              onChanged: (t) {
                if (t != null) app.setTerm(t);
              },
            ),
          ),
          FilterBox<int>(
            label: 'Instructor',
            allLabel: 'All instructors',
            value: _teacher,
            width: 210,
            items: [for (final t in app.teachers) (t.id!, t.displayName)],
            onChanged: (v) => setState(() => _teacher = v),
          ),
          FilterBox<int>(
            label: 'Room',
            allLabel: 'All rooms',
            value: _room,
            width: 150,
            items: [for (final r in app.rooms) (r.id!, r.number)],
            onChanged: (v) => setState(() => _room = v),
          ),
          FilterBox<int>(
            label: 'Section',
            allLabel: 'All sections',
            value: _section,
            width: 200,
            items: [for (final s in app.sections) (s.id!, s.label)],
            onChanged: (v) => setState(() => _section = v),
          ),
          if (_teacher != null || _room != null || _section != null)
            TextButton.icon(
              onPressed: () =>
                  setState(() => _teacher = _room = _section = null),
              icon: const Icon(Icons.filter_alt_off_rounded, size: 18),
              label: const Text('Reset'),
            ),
        ],
      ),
    );
  }

  Widget _actions() {
    return Panel(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      child: Wrap(
        spacing: 12,
        runSpacing: 12,
        crossAxisAlignment: WrapCrossAlignment.center,
        alignment: WrapAlignment.spaceBetween,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: _busy
                    ? const SizedBox(
                        key: ValueKey('busy'),
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: AppColors.coral,
                        ),
                      )
                    : Icon(
                        _kind.icon,
                        key: ValueKey(_kind),
                        color: _kind.color,
                      ),
              ),
              const SizedBox(width: 10),
              Text(
                'Actions · ${_kind.label}',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ],
          ),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              BubbleButton(
                key: const Key('print_report'),
                label: 'Print',
                icon: Icons.print_rounded,
                onPressed: _busy ? null : _print,
              ),
              OutlinedButton.icon(
                key: const Key('export_pdf'),
                onPressed: _busy ? null : () => _export([_kind]),
                icon: const Icon(Icons.picture_as_pdf_rounded),
                label: const Text('Export PDF'),
              ),
              OutlinedButton.icon(
                key: const Key('export_all'),
                onPressed: _busy ? null : () => _export(ReportKind.values),
                icon: const Icon(Icons.library_books_rounded),
                label: const Text('Export PDF (All)'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _inAppPreview(ReportData r) {
    final (headers, rows) = r.summary(_kind);
    final classes = r.classes;
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(_kind.icon, color: _kind.color),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  _kind.label,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Flexible(child: Tag(r.filterText, color: _kind.color)),
            ],
          ),
          const SizedBox(height: 14),
          if (rows.isNotEmpty)
            BubbleTable(
              minWidth: 760,
              pageKey: '$_kind',
              columns: [
                for (final (i, h) in headers.indexed)
                  Col(h, flex: i == 0 ? 4 : 2),
              ],
              rows: [
                for (final row in rows)
                  Row2([
                    for (final (i, cell) in row.indexed)
                      Text(
                        cell,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: i == 0
                              ? FontWeight.w700
                              : FontWeight.w500,
                          fontSize: 13,
                        ),
                      ),
                  ]),
              ],
            ),
          if (r.single(_kind) && classes.isNotEmpty) ...[
            const SizedBox(height: 16),
            Timetable(
              classes: classes,
              details: (s) => [
                s.sectionLabel,
                s.teacherName,
                'Room ${s.roomNumber}',
              ],
              conflicted: app.conflictedIds,
            ),
          ],
          if (_kind == ReportKind.classSchedule) ...[
            if (r.single(_kind)) const SizedBox(height: 16),
            BubbleTable(
              minWidth: 860,
              pageKey: 'cls$_teacher$_room$_section',
              columns: const [
                Col('Subject Code', flex: 2),
                Col('Subject Name', flex: 4),
                Col('Teacher', flex: 4),
                Col('Room', flex: 2),
                Col('Grade / Section', flex: 4),
                Col('Day', flex: 2),
                Col('Time', flex: 4),
              ],
              empty: const EmptyState(
                icon: Icons.event_busy_rounded,
                title: 'No classes match these filters',
              ),
              rows: [
                for (final s in classes.take(60))
                  Row2(
                    tint: app.conflictedIds.contains(s.id)
                        ? AppColors.dangerSoft
                        : null,
                    [
                      Tag(s.subjectCode, color: subjectColor(s.subjectCode)),
                      Text(
                        s.subjectName,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        s.teacherName,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        s.roomNumber,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        s.sectionLabel,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(dayAbbr(s.day)),
                      Text(s.timeRange, style: const TextStyle(fontSize: 12.5)),
                    ],
                  ),
              ],
            ),
            if (classes.length > 60)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(
                  'Showing 60 of ${classes.length} — the PDF lists every class.',
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 12.5,
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _ReportCard extends StatelessWidget {
  const _ReportCard({
    required this.kind,
    required this.metrics,
    required this.selected,
    required this.onSelect,
    required this.onPreview,
  });
  final ReportKind kind;
  final List<(String, String)> metrics;
  final bool selected;
  final VoidCallback onSelect;
  final VoidCallback onPreview;

  @override
  Widget build(BuildContext context) {
    final c = kind.color;
    return HoverLift(
      key: Key('report_${kind.name}'),
      onTap: onSelect,
      glow: c,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
        height: 340,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: selected
              ? Color.alphaBlend(c.withValues(alpha: 0.12), AppColors.surface)
              : AppColors.surface,
          borderRadius: BorderRadius.circular(selected ? 34 : 28),
          border: Border.all(
            color: selected ? c : Colors.white.withValues(alpha: 0.06),
            width: selected ? 2 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                AnimatedRotation(
                  turns: selected ? 0 : -0.05,
                  duration: const Duration(milliseconds: 400),
                  curve: Curves.easeOutBack,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 350),
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      color: selected ? c : c.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Icon(
                      kind.icon,
                      color: selected ? AppColors.charcoal : c,
                    ),
                  ),
                ),
                const Spacer(),
                AnimatedScale(
                  scale: selected ? 1 : 0,
                  duration: const Duration(milliseconds: 350),
                  curve: Curves.easeOutBack,
                  child: Icon(Icons.check_circle_rounded, color: c),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              kind.label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 2),
            Text(
              kind.description,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: AppColors.muted, fontSize: 12),
            ),
            const SizedBox(height: 10),
            for (final (label, value) in metrics)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        label,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.silver,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    Text(
                      value,
                      style: TextStyle(
                        color: c,
                        fontWeight: FontWeight.w800,
                        fontSize: 13.5,
                      ),
                    ),
                  ],
                ),
              ),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                key: Key('preview_${kind.name}'),
                onPressed: onPreview,
                style: OutlinedButton.styleFrom(
                  foregroundColor: c,
                  side: BorderSide(color: c.withValues(alpha: 0.6)),
                ),
                icon: const Icon(Icons.visibility_rounded, size: 18),
                label: const Text('Preview Report'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
