import 'package:flutter/foundation.dart';

import 'db/database.dart';
import 'models.dart';
import 'nav.dart';

// App state
class AppState extends ChangeNotifier {
  AppState(this.db);

  final AppDatabase db;

  // Active term
  Term term = Term.current;

  List<Subject> subjects = const [];
  List<Teacher> teachers = const [];
  List<Room> rooms = const [];
  List<Section> sections = const [];

  // Schedules
  List<ScheduleView> schedules = const [];
  List<Conflict> conflicts = const [];

  // Conflicted ids
  Set<int> conflictedIds = const {};

  // Page switch
  final pageRequest = ValueNotifier<AppPage?>(null);

  // Form prefill
  Schedule? draft;

  // Pending action
  String? pendingAction;

  Future<void> reload() async {
    subjects = await db.subjects();
    teachers = await db.teachers();
    rooms = await db.rooms();
    sections = await db.sections();
    schedules = await db.schedules(term: term);
    conflicts = await db.conflicts(term: term);
    conflictedIds = {
      for (final c in conflicts) ...[c.a.id, c.b.id],
    };
    notifyListeners();
  }

  Future<void> setTerm(Term t) async {
    term = t;
    await reload();
  }

  // Save and reload
  Future<void> run(Future<void> Function(AppDatabase db) change) async {
    await change(db);
    await reload();
  }

  void go(AppPage page, {String? action, Schedule? draft}) {
    pendingAction = action;
    if (draft != null) this.draft = draft;
    pageRequest.value = null;
    pageRequest.value = page;
  }

  // Conflicts of a class
  List<ConflictType> conflictsOf(int scheduleId) => [
    for (final c in conflicts)
      if (c.a.id == scheduleId || c.b.id == scheduleId) c.type,
  ];

  // Computed values

  List<ScheduleView> classesOfTeacher(int id) =>
      schedules.where((s) => s.teacherId == id).toList();

  // Teaching units
  int unitsOf(int teacherId) {
    final seen = <(int, int)>{};
    var units = 0;
    for (final s in classesOfTeacher(teacherId)) {
      if (seen.add((s.subjectId, s.sectionId))) units += s.units;
    }
    return units;
  }

  double hoursOfTeacher(int id) =>
      classesOfTeacher(id).fold(0, (s, c) => s + c.minutes) / 60;

  // Days and time range
  (String, String)? scheduleSummary(Iterable<ScheduleView> classes) {
    if (classes.isEmpty) return null;
    final days = [
      for (final d in kDays)
        if (classes.any((c) => c.day == d)) dayAbbr(d),
    ];
    final start = classes
        .map((c) => c.start)
        .reduce((a, b) => a.compareTo(b) <= 0 ? a : b);
    final end = classes
        .map((c) => c.end)
        .reduce((a, b) => a.compareTo(b) >= 0 ? a : b);
    return (days.join(', '), formatRange(start, end));
  }

  // Room hours
  double roomHours(int roomId) =>
      schedules
          .where((s) => s.roomId == roomId)
          .fold(0, (s, c) => s + c.minutes) /
      60;

  // Weekly room capacity
  static const double weeklyCapacityHours = 6 * 12;

  // Room status
  String roomStatus(Room r, [DateTime? now]) {
    if (r.status == 'Maintenance') return 'Maintenance';
    final t = now ?? DateTime.now();
    if (t.weekday > 6) return 'Available';
    final day = kDays[t.weekday - 1];
    final m = t.hour * 60 + t.minute;
    final busy = schedules.any(
      (s) =>
          s.roomId == r.id &&
          s.day == day &&
          toMinutes(s.start) <= m &&
          m < toMinutes(s.end),
    );
    return busy ? 'In Use' : 'Available';
  }

  // Room utilization
  double get roomUtilization {
    final usable = rooms.where((r) => r.status != 'Maintenance').toList();
    if (usable.isEmpty) return 0;
    final booked = usable.fold(0.0, (s, r) => s + roomHours(r.id!));
    return (booked / (usable.length * weeklyCapacityHours)).clamp(0, 1);
  }

  // Peak usage
  String get peakUsage {
    var best = 0;
    String? label;
    for (final d in kDays) {
      for (var h = 7; h < 19; h++) {
        final m = h * 60 + 30;
        final n = schedules
            .where(
              (s) =>
                  s.day == d && toMinutes(s.start) <= m && m < toMinutes(s.end),
            )
            .map((s) => s.roomId)
            .toSet()
            .length;
        if (n > best) {
          best = n;
          label =
              '${dayAbbr(d)} ${formatTime('${h.toString().padLeft(2, '0')}:00')}';
        }
      }
    }
    return label ?? '—';
  }
}

// Global state
late final AppState app;
