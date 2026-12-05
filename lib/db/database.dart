import 'package:sqflite_common/sqlite_api.dart';

import '../models.dart';
import 'seed.dart';

/// Thrown when a save would break a rule (duplicate code, bad times…).
class ValidationException implements Exception {
  const ValidationException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// All database access for the app: schema, CRUD and conflict detection.
///
/// Times are stored as zero-padded "HH:MM" text, so SQL can compare them
/// directly ("08:00" < "09:30").
class AppDatabase {
  AppDatabase._(this.db);

  final Database db;

  static const _version = 2;
  static const _tables = [
    'schedules',
    'subjects',
    'teachers',
    'rooms',
    'sections',
  ];

  static const _dayOrder =
      "CASE s.day WHEN 'Monday' THEN 1 WHEN 'Tuesday' THEN 2 "
      "WHEN 'Wednesday' THEN 3 WHEN 'Thursday' THEN 4 WHEN 'Friday' THEN 5 "
      "WHEN 'Saturday' THEN 6 ELSE 7 END";

  static Future<AppDatabase> open(
    DatabaseFactory factory, {
    String path = 'class_scheduler.db',
    bool seed = true,
  }) async {
    final db = await factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: _version,
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: (db, _) => _createSchema(db),
        // Older versions had fewer columns: rebuild with the new layout.
        onUpgrade: (db, _, _) async {
          for (final t in _tables) {
            await db.execute('DROP TABLE IF EXISTS $t');
          }
          await _createSchema(db);
        },
      ),
    );
    final app = AppDatabase._(db);
    if (seed && await app._isEmpty()) await app.loadSampleData();
    return app;
  }

  static Future<void> _createSchema(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE subjects (
        id          INTEGER PRIMARY KEY AUTOINCREMENT,
        code        TEXT NOT NULL UNIQUE COLLATE NOCASE,
        name        TEXT NOT NULL,
        units       INTEGER NOT NULL DEFAULT 3,
        department  TEXT NOT NULL DEFAULT 'General',
        description TEXT NOT NULL DEFAULT ''
      )''');
    await db.execute('''
      CREATE TABLE teachers (
        id         INTEGER PRIMARY KEY AUTOINCREMENT,
        title      TEXT NOT NULL DEFAULT 'Prof.',
        name       TEXT NOT NULL,
        department TEXT NOT NULL DEFAULT '',
        email      TEXT NOT NULL DEFAULT ''
      )''');
    await db.execute('''
      CREATE TABLE rooms (
        id       INTEGER PRIMARY KEY AUTOINCREMENT,
        number   TEXT NOT NULL UNIQUE COLLATE NOCASE,
        building TEXT NOT NULL DEFAULT 'Building A',
        floor    INTEGER NOT NULL DEFAULT 1,
        capacity INTEGER NOT NULL DEFAULT 40,
        type     TEXT NOT NULL DEFAULT 'Lecture',
        status   TEXT NOT NULL DEFAULT 'Available'
      )''');
    await db.execute('''
      CREATE TABLE sections (
        id          INTEGER PRIMARY KEY AUTOINCREMENT,
        grade_level TEXT NOT NULL,
        name        TEXT NOT NULL,
        adviser     TEXT NOT NULL DEFAULT '',
        students    INTEGER NOT NULL DEFAULT 40,
        UNIQUE (grade_level, name)
      )''');
    await db.execute('''
      CREATE TABLE schedules (
        id          INTEGER PRIMARY KEY AUTOINCREMENT,
        subject_id  INTEGER NOT NULL REFERENCES subjects(id) ON DELETE CASCADE,
        teacher_id  INTEGER NOT NULL REFERENCES teachers(id) ON DELETE CASCADE,
        room_id     INTEGER NOT NULL REFERENCES rooms(id)    ON DELETE CASCADE,
        section_id  INTEGER NOT NULL REFERENCES sections(id) ON DELETE CASCADE,
        day         TEXT NOT NULL CHECK (day IN ('Monday','Tuesday','Wednesday',
                                               'Thursday','Friday','Saturday')),
        start_time  TEXT NOT NULL,
        end_time    TEXT NOT NULL,
        semester    TEXT NOT NULL DEFAULT '1st Semester',
        school_year TEXT NOT NULL DEFAULT '2026-2027',
        CHECK (start_time < end_time)
      )''');
    await db.execute(
      'CREATE INDEX idx_schedules_term_day ON schedules(semester, school_year, day)',
    );
  }

  Future<bool> _isEmpty() async {
    final r = await db.rawQuery('SELECT COUNT(*) AS n FROM subjects');
    return (r.first['n'] as int) == 0;
  }

  Future<void> close() => db.close();

  // ───────────────────────── Generic helpers ─────────────────────────

  Future<int> _save(String table, int? id, Map<String, Object?> row) async {
    try {
      if (id == null) return await db.insert(table, row);
      await db.update(table, row, where: 'id = ?', whereArgs: [id]);
      return id;
    } on DatabaseException catch (e) {
      if (e.isUniqueConstraintError()) {
        throw const ValidationException('That record already exists.');
      }
      rethrow;
    }
  }

  Future<void> _delete(String table, int id) =>
      db.delete(table, where: 'id = ?', whereArgs: [id]);

  /// How many schedules (in any term) use a subject / teacher / room / section.
  Future<int> scheduleCount(String column, int id) async {
    final r = await db.rawQuery(
      'SELECT COUNT(*) AS n FROM schedules WHERE $column = ?',
      [id],
    );
    return r.first['n'] as int;
  }

  // ───────────────────────── Subjects ─────────────────────────

  Future<List<Subject>> subjects() async => (await db.query(
    'subjects',
    orderBy: 'code COLLATE NOCASE',
  )).map(Subject.fromRow).toList();

  Future<int> saveSubject(Subject s) async {
    if (s.code.trim().isEmpty || s.name.trim().isEmpty) {
      throw const ValidationException('Subject code and name are required.');
    }
    try {
      return await _save('subjects', s.id, s.toRow());
    } on ValidationException {
      throw ValidationException(
        'Subject code "${s.code.trim()}" is already used.',
      );
    }
  }

  Future<void> deleteSubject(int id) => _delete('subjects', id);

  // ───────────────────────── Teachers ─────────────────────────

  Future<List<Teacher>> teachers() async => (await db.query(
    'teachers',
    orderBy: 'name COLLATE NOCASE',
  )).map(Teacher.fromRow).toList();

  Future<int> saveTeacher(Teacher t) {
    if (t.name.trim().isEmpty) {
      throw const ValidationException('Teacher name is required.');
    }
    return _save('teachers', t.id, t.toRow());
  }

  Future<void> deleteTeacher(int id) => _delete('teachers', id);

  // ───────────────────────── Rooms ─────────────────────────

  Future<List<Room>> rooms() async => (await db.query(
    'rooms',
    orderBy: 'number COLLATE NOCASE',
  )).map(Room.fromRow).toList();

  Future<int> saveRoom(Room r) async {
    if (r.number.trim().isEmpty) {
      throw const ValidationException('Room number is required.');
    }
    try {
      return await _save('rooms', r.id, r.toRow());
    } on ValidationException {
      throw ValidationException('Room "${r.number.trim()}" already exists.');
    }
  }

  Future<void> deleteRoom(int id) => _delete('rooms', id);

  // ───────────────────────── Sections ─────────────────────────

  Future<List<Section>> sections() async => (await db.query(
    'sections',
    orderBy: 'grade_level COLLATE NOCASE, name COLLATE NOCASE',
  )).map(Section.fromRow).toList();

  Future<int> saveSection(Section s) async {
    if (s.gradeLevel.trim().isEmpty || s.name.trim().isEmpty) {
      throw const ValidationException(
        'Grade level and section name are required.',
      );
    }
    try {
      return await _save('sections', s.id, s.toRow());
    } on ValidationException {
      throw ValidationException('Section "${s.label}" already exists.');
    }
  }

  Future<void> deleteSection(int id) => _delete('sections', id);

  // ───────────────────────── Schedules ─────────────────────────

  static const _viewSql = '''
    SELECT s.id, s.subject_id, s.teacher_id, s.room_id, s.section_id,
           s.day, s.start_time, s.end_time, s.semester, s.school_year,
           sub.code AS subject_code, sub.name AS subject_name, sub.units,
           TRIM(t.title || ' ' || t.name) AS teacher_name,
           r.number AS room_number,
           sec.grade_level, sec.name AS section_name
    FROM schedules s
    JOIN subjects sub ON sub.id = s.subject_id
    JOIN teachers t   ON t.id   = s.teacher_id
    JOIN rooms r      ON r.id   = s.room_id
    JOIN sections sec ON sec.id = s.section_id''';

  /// Schedules of one term (or every term), with all names joined in,
  /// ordered by day then start time.
  Future<List<ScheduleView>> schedules({Term? term}) async {
    final rows = term == null
        ? await db.rawQuery('$_viewSql ORDER BY $_dayOrder, s.start_time')
        : await db.rawQuery(
            '$_viewSql WHERE s.semester = ? AND s.school_year = ? '
            'ORDER BY $_dayOrder, s.start_time',
            [term.semester, term.schoolYear],
          );
    return rows.map(ScheduleView.fromRow).toList();
  }

  /// Terms that have at least one schedule.
  Future<List<Term>> usedTerms() async {
    final rows = await db.rawQuery(
      'SELECT DISTINCT semester, school_year FROM schedules ORDER BY school_year, semester',
    );
    return [
      for (final r in rows)
        Term(r['semester'] as String, r['school_year'] as String),
    ];
  }

  void _check(Schedule s) {
    if (!kDays.contains(s.day)) {
      throw ValidationException('Invalid day "${s.day}".');
    }
    if (toMinutes(s.end) <= toMinutes(s.start)) {
      throw const ValidationException('End time must be after start time.');
    }
  }

  Future<int> saveSchedule(Schedule s) {
    _check(s);
    return _save('schedules', s.id, s.toRow());
  }

  /// Saves several classes at once (e.g. a MWF pattern) in one transaction.
  Future<void> saveSchedules(List<Schedule> list) async {
    list.forEach(_check);
    await db.transaction((txn) async {
      for (final s in list) {
        if (s.id == null) {
          await txn.insert('schedules', s.toRow());
        } else {
          await txn.update(
            'schedules',
            s.toRow(),
            where: 'id = ?',
            whereArgs: [s.id],
          );
        }
      }
    });
  }

  Future<void> deleteSchedule(int id) => _delete('schedules', id);

  // ───────────────────────── Conflict detection ─────────────────────────
  //
  // Two classes conflict when they are in the same term, on the same day,
  // their times overlap (a.start < b.end AND b.start < a.end) and they share
  // a teacher, a room or a section.

  static const _overlap =
      'a.semester = b.semester AND a.school_year = b.school_year '
      'AND a.day = b.day AND a.start_time < b.end_time AND b.start_time < a.end_time';

  /// All conflicts in one term.
  Future<List<Conflict>> conflicts({Term term = Term.current}) async {
    const termFilter = 'a.semester = ? AND a.school_year = ?';
    final args = [term.semester, term.schoolYear];
    final rows = await db.rawQuery(
      '''
      SELECT 'teacher' AS type, a.id AS a_id, b.id AS b_id
        FROM schedules a JOIN schedules b ON a.id < b.id
        WHERE $termFilter AND $_overlap AND a.teacher_id = b.teacher_id
      UNION ALL
      SELECT 'room', a.id, b.id
        FROM schedules a JOIN schedules b ON a.id < b.id
        WHERE $termFilter AND $_overlap AND a.room_id = b.room_id
      UNION ALL
      SELECT 'section', a.id, b.id
        FROM schedules a JOIN schedules b ON a.id < b.id
        WHERE $termFilter AND $_overlap AND a.section_id = b.section_id''',
      [...args, ...args, ...args],
    );
    if (rows.isEmpty) return const [];
    final byId = {for (final s in await schedules(term: term)) s.id: s};
    return [
      for (final r in rows)
        Conflict(
          ConflictType.values.byName(r['type'] as String),
          byId[r['a_id']]!,
          byId[r['b_id']]!,
        ),
    ];
  }

  /// Conflicts that [candidate] would cause with existing schedules of the
  /// same term, ignoring the schedule being edited (its own id). Used to
  /// validate the schedule form before saving.
  Future<List<Conflict>> conflictsFor(Schedule candidate) async {
    if (toMinutes(candidate.end) <= toMinutes(candidate.start)) return const [];
    final rows = await db.rawQuery(
      '''
      $_viewSql
      WHERE s.semester = ? AND s.school_year = ? AND s.day = ?
        AND s.start_time < ? AND ? < s.end_time
        AND s.id != ?
        AND (s.teacher_id = ? OR s.room_id = ? OR s.section_id = ?)
      ORDER BY s.start_time''',
      [
        candidate.semester,
        candidate.schoolYear,
        candidate.day,
        candidate.end,
        candidate.start,
        candidate.id ?? -1,
        candidate.teacherId,
        candidate.roomId,
        candidate.sectionId,
      ],
    );
    if (rows.isEmpty) return const [];
    final self = await _previewOf(candidate);
    return [
      for (final other in rows.map(ScheduleView.fromRow)) ...[
        if (other.teacherId == candidate.teacherId)
          Conflict(ConflictType.teacher, self, other),
        if (other.roomId == candidate.roomId)
          Conflict(ConflictType.room, self, other),
        if (other.sectionId == candidate.sectionId)
          Conflict(ConflictType.section, self, other),
      ],
    ];
  }

  /// Builds a ScheduleView for a schedule that may not be saved yet.
  Future<ScheduleView> _previewOf(Schedule s) async {
    Future<Map<String, Object?>> one(String sql, int id) async =>
        (await db.rawQuery(sql, [id])).first;
    final sub = await one(
      'SELECT code, name, units FROM subjects WHERE id = ?',
      s.subjectId,
    );
    final t = await one(
      "SELECT TRIM(title || ' ' || name) AS n FROM teachers WHERE id = ?",
      s.teacherId,
    );
    final r = await one('SELECT number FROM rooms WHERE id = ?', s.roomId);
    final sec = await one(
      'SELECT grade_level, name FROM sections WHERE id = ?',
      s.sectionId,
    );
    return ScheduleView(
      id: s.id ?? -1,
      subjectId: s.subjectId,
      teacherId: s.teacherId,
      roomId: s.roomId,
      sectionId: s.sectionId,
      subjectCode: sub['code'] as String,
      subjectName: sub['name'] as String,
      units: sub['units'] as int,
      teacherName: t['n'] as String,
      roomNumber: r['number'] as String,
      sectionLabel: '${sec['grade_level']} - ${sec['name']}',
      day: s.day,
      start: s.start,
      end: s.end,
      semester: s.semester,
      schoolYear: s.schoolYear,
    );
  }

  // ───────────────────────── Sample data ─────────────────────────

  /// Deletes everything and loads the sample school (with a few deliberate
  /// conflicts so the detection can be demonstrated).
  Future<void> loadSampleData() async {
    await db.transaction((txn) async {
      for (final t in _tables) {
        await txn.delete(t);
      }
      await txn.execute('DELETE FROM sqlite_sequence');
      await seedSampleData(txn);
    });
  }

  /// Deletes every record (start from a blank school).
  Future<void> clearAll() async {
    await db.transaction((txn) async {
      for (final t in _tables) {
        await txn.delete(t);
      }
    });
  }
}
