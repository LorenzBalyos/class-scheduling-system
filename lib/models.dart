/// Data models for the Class Scheduling System.
library;

/// School days, in display order.
const List<String> kDays = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
];

/// "Monday" → "Mon".
String dayAbbr(String day) => day.substring(0, 3);

/// Day choices in the schedule form: single days and common patterns.
/// A pattern like MWF creates one class record per day.
const Map<String, List<String>> kDayChoices = {
  'Monday': ['Monday'],
  'Tuesday': ['Tuesday'],
  'Wednesday': ['Wednesday'],
  'Thursday': ['Thursday'],
  'Friday': ['Friday'],
  'Saturday': ['Saturday'],
  'MWF': ['Monday', 'Wednesday', 'Friday'],
  'TTh': ['Tuesday', 'Thursday'],
  'MW': ['Monday', 'Wednesday'],
  'ThF': ['Thursday', 'Friday'],
};

const List<String> kSemesters = ['1st Semester', '2nd Semester', 'Summer'];
const List<String> kSchoolYears = ['2025-2026', '2026-2027', '2027-2028'];

/// A semester of a school year; schedules only conflict within one term.
class Term {
  const Term(this.semester, this.schoolYear);
  final String semester;
  final String schoolYear;

  static const current = Term('1st Semester', '2026-2027');

  String get label => '$semester · SY $schoolYear';

  static List<Term> get all => [
    for (final y in kSchoolYears)
      for (final s in kSemesters) Term(s, y),
  ];

  @override
  bool operator ==(Object other) =>
      other is Term &&
      other.semester == semester &&
      other.schoolYear == schoolYear;

  @override
  int get hashCode => Object.hash(semester, schoolYear);
}

/// Selectable class times in 30-minute steps, stored as "HH:MM" (24-hour).
final List<String> kTimeSlots = [
  for (var m = 7 * 60; m <= 21 * 60; m += 30)
    '${(m ~/ 60).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}',
];

/// "13:30" → minutes since midnight (810).
int toMinutes(String hhmm) {
  final p = hhmm.split(':');
  return int.parse(p[0]) * 60 + int.parse(p[1]);
}

/// "13:30" → "1:30 PM".
String formatTime(String hhmm) {
  final m = toMinutes(hhmm);
  final h = m ~/ 60, min = m % 60;
  final h12 = h % 12 == 0 ? 12 : h % 12;
  return '$h12:${min.toString().padLeft(2, '0')} ${h < 12 ? 'AM' : 'PM'}';
}

String formatRange(String start, String end) =>
    '${formatTime(start)} – ${formatTime(end)}';

/// "Prof. Maria Santos" → "MS".
String initials(String name) {
  final parts = name
      .split(RegExp(r'\s+'))
      .where((p) => p.isNotEmpty && !p.endsWith('.'))
      .toList();
  if (parts.isEmpty) return '?';
  final first = parts.first[0];
  final last = parts.length > 1 ? parts.last[0] : '';
  return (first + last).toUpperCase();
}

const List<String> kDepartments = [
  'Mathematics',
  'Science',
  'English',
  'Filipino',
  'ICT',
  'Business',
  'MAPEH',
  'Social Studies',
  'General',
];

class Subject {
  const Subject({
    this.id,
    required this.code,
    required this.name,
    this.units = 3,
    this.department = 'General',
    this.description = '',
  });

  final int? id;
  final String code;
  final String name;
  final int units;
  final String department;
  final String description;

  Map<String, Object?> toRow() => {
    'code': code.trim(),
    'name': name.trim(),
    'units': units,
    'department': department,
    'description': description.trim(),
  };

  static Subject fromRow(Map<String, Object?> r) => Subject(
    id: r['id'] as int,
    code: r['code'] as String,
    name: r['name'] as String,
    units: r['units'] as int,
    department: r['department'] as String,
    description: r['description'] as String,
  );
}

const List<String> kTitles = ['Prof.', 'Dr.', 'Engr.', 'Mr.', 'Ms.', 'Mrs.'];

class Teacher {
  const Teacher({
    this.id,
    this.title = 'Prof.',
    required this.name,
    this.department = '',
    this.email = '',
  });

  final int? id;
  final String title;
  final String name;
  final String department;
  final String email;

  /// "Prof. Maria Santos"
  String get displayName => title.isEmpty ? name : '$title $name';

  Map<String, Object?> toRow() => {
    'title': title,
    'name': name.trim(),
    'department': department.trim(),
    'email': email.trim(),
  };

  static Teacher fromRow(Map<String, Object?> r) => Teacher(
    id: r['id'] as int,
    title: r['title'] as String,
    name: r['name'] as String,
    department: r['department'] as String,
    email: r['email'] as String,
  );
}

const List<String> kRoomTypes = [
  'Lecture',
  'Laboratory',
  'Computer Lab',
  'Court',
];
const List<String> kBuildings = ['Building A', 'Building B', 'Covered Court'];

/// Statuses a room can be set to. "In Use" is not stored: it is worked out
/// live from the classes happening right now.
const List<String> kRoomStatuses = ['Available', 'Maintenance'];

class Room {
  const Room({
    this.id,
    required this.number,
    this.building = 'Building A',
    this.floor = 1,
    this.capacity = 40,
    this.type = 'Lecture',
    this.status = 'Available',
  });

  final int? id;
  final String number;
  final String building;
  final int floor;
  final int capacity;
  final String type;
  final String status;

  /// "Building A, Floor 1" (the covered court has no floors).
  String get location =>
      building == 'Covered Court' ? building : '$building, Floor $floor';

  Map<String, Object?> toRow() => {
    'number': number.trim(),
    'building': building,
    'floor': floor,
    'capacity': capacity,
    'type': type,
    'status': status,
  };

  static Room fromRow(Map<String, Object?> r) => Room(
    id: r['id'] as int,
    number: r['number'] as String,
    building: r['building'] as String,
    floor: r['floor'] as int,
    capacity: r['capacity'] as int,
    type: r['type'] as String,
    status: r['status'] as String,
  );
}

class Section {
  const Section({
    this.id,
    required this.gradeLevel,
    required this.name,
    this.adviser = '',
    this.students = 40,
  });

  final int? id;
  final String gradeLevel;
  final String name;
  final String adviser;
  final int students;

  /// e.g. "Grade 11 - STEM A"
  String get label => '$gradeLevel - $name';

  Map<String, Object?> toRow() => {
    'grade_level': gradeLevel.trim(),
    'name': name.trim(),
    'adviser': adviser.trim(),
    'students': students,
  };

  static Section fromRow(Map<String, Object?> r) => Section(
    id: r['id'] as int,
    gradeLevel: r['grade_level'] as String,
    name: r['name'] as String,
    adviser: r['adviser'] as String,
    students: r['students'] as int,
  );
}

/// A schedule as stored in the `schedules` table (foreign keys only).
class Schedule {
  const Schedule({
    this.id,
    required this.subjectId,
    required this.teacherId,
    required this.roomId,
    required this.sectionId,
    required this.day,
    required this.start,
    required this.end,
    this.semester = '1st Semester',
    this.schoolYear = '2026-2027',
  });

  final int? id;
  final int subjectId;
  final int teacherId;
  final int roomId;
  final int sectionId;
  final String day;
  final String start;
  final String end;
  final String semester;
  final String schoolYear;

  Term get term => Term(semester, schoolYear);

  Schedule copyWith({String? day, int? id}) => Schedule(
    id: id ?? this.id,
    subjectId: subjectId,
    teacherId: teacherId,
    roomId: roomId,
    sectionId: sectionId,
    day: day ?? this.day,
    start: start,
    end: end,
    semester: semester,
    schoolYear: schoolYear,
  );

  Map<String, Object?> toRow() => {
    'subject_id': subjectId,
    'teacher_id': teacherId,
    'room_id': roomId,
    'section_id': sectionId,
    'day': day,
    'start_time': start,
    'end_time': end,
    'semester': semester,
    'school_year': schoolYear,
  };
}

/// A schedule joined with the names of its subject, teacher, room and
/// section — everything a schedule record must show.
class ScheduleView {
  const ScheduleView({
    required this.id,
    required this.subjectId,
    required this.teacherId,
    required this.roomId,
    required this.sectionId,
    required this.subjectCode,
    required this.subjectName,
    required this.units,
    required this.teacherName,
    required this.roomNumber,
    required this.sectionLabel,
    required this.day,
    required this.start,
    required this.end,
    this.semester = '1st Semester',
    this.schoolYear = '2026-2027',
  });

  final int id;
  final int subjectId;
  final int teacherId;
  final int roomId;
  final int sectionId;
  final String subjectCode;
  final String subjectName;
  final int units;
  final String teacherName;
  final String roomNumber;
  final String sectionLabel;
  final String day;
  final String start;
  final String end;
  final String semester;
  final String schoolYear;

  String get timeRange => formatRange(start, end);
  int get minutes => toMinutes(end) - toMinutes(start);
  Term get term => Term(semester, schoolYear);

  Schedule get schedule => Schedule(
    id: id,
    subjectId: subjectId,
    teacherId: teacherId,
    roomId: roomId,
    sectionId: sectionId,
    day: day,
    start: start,
    end: end,
    semester: semester,
    schoolYear: schoolYear,
  );

  static ScheduleView fromRow(Map<String, Object?> r) => ScheduleView(
    id: r['id'] as int,
    subjectId: r['subject_id'] as int,
    teacherId: r['teacher_id'] as int,
    roomId: r['room_id'] as int,
    sectionId: r['section_id'] as int,
    subjectCode: r['subject_code'] as String,
    subjectName: r['subject_name'] as String,
    units: r['units'] as int,
    teacherName: r['teacher_name'] as String,
    roomNumber: r['room_number'] as String,
    sectionLabel: '${r['grade_level']} - ${r['section_name']}',
    day: r['day'] as String,
    start: r['start_time'] as String,
    end: r['end_time'] as String,
    semester: r['semester'] as String,
    schoolYear: r['school_year'] as String,
  );

  /// Text used by the search box.
  String get searchText =>
      '$subjectCode $subjectName $teacherName $roomNumber $sectionLabel $day'
          .toLowerCase();
}

enum ConflictType {
  teacher(
    'Teacher conflict',
    'The same teacher has two classes at the same time.',
  ),
  room('Room conflict', 'Two classes use the same room at the same time.'),
  section(
    'Section conflict',
    'The same section has two classes at the same time.',
  );

  const ConflictType(this.label, this.explanation);
  final String label;
  final String explanation;
}

/// Two schedules that overlap on the same day and share a teacher, room or
/// section.
class Conflict {
  const Conflict(this.type, this.a, this.b);

  final ConflictType type;
  final ScheduleView a;
  final ScheduleView b;

  /// What the two classes share, e.g. the teacher's name.
  String get sharedWith => switch (type) {
    ConflictType.teacher => a.teacherName,
    ConflictType.room => 'Room ${a.roomNumber}',
    ConflictType.section => a.sectionLabel,
  };

  /// The overlapping time window.
  String get overlap {
    final s = toMinutes(a.start) > toMinutes(b.start) ? a.start : b.start;
    final e = toMinutes(a.end) < toMinutes(b.end) ? a.end : b.end;
    return formatRange(s, e);
  }

  /// One-line summary, e.g. "Prof. Maria Santos double-booked · Thu 9:30 AM".
  String get summary {
    final what = switch (type) {
      ConflictType.teacher => '${a.teacherName} double-booked',
      ConflictType.room => 'Room ${a.roomNumber} double-booked',
      ConflictType.section => '${a.sectionLabel} has overlapping classes',
    };
    final s = toMinutes(a.start) > toMinutes(b.start) ? a.start : b.start;
    return '$what · ${dayAbbr(a.day)} ${formatTime(s)}';
  }
}
