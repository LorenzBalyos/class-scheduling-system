import 'package:class_scheduler/db/database.dart';
import 'package:class_scheduler/models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late AppDatabase app;

  setUpAll(sqfliteFfiInit);
  setUp(() async {
    app = await AppDatabase.open(
      databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
  });
  tearDown(() => app.close());

  test('sample data loads with exactly three deliberate conflicts', () async {
    expect((await app.subjects()).length, 14);
    expect((await app.teachers()).length, 12);
    expect((await app.rooms()).length, 10);
    expect((await app.sections()).length, 5);
    final all = await app.schedules(term: Term.current);
    expect(all.length, 52);
    expect(all.where((s) => s.day == 'Saturday').length, 6);
    expect(all.any((s) => s.subjectCode == 'P.E'), isTrue);
    expect(all.first.teacherName, startsWith('Prof. '));

    final conflicts = await app.conflicts();
    expect(
      conflicts.length,
      3,
      reason: conflicts.map((c) => c.summary).join('\n'),
    );
    expect(conflicts.map((c) => c.type).toSet(), ConflictType.values.toSet());

    final teacher = conflicts.firstWhere((c) => c.type == ConflictType.teacher);
    expect(teacher.sharedWith, 'Prof. Maria Santos');
    expect(teacher.overlap, '9:30 AM – 10:30 AM');
    final room = conflicts.firstWhere((c) => c.type == ConflictType.room);
    expect(room.sharedWith, 'Room A101');
    final section = conflicts.firstWhere((c) => c.type == ConflictType.section);
    expect(section.sharedWith, 'Grade 11 - STEM A');
  });

  test('conflicts only count within the same term', () async {
    final busy = (await app.schedules(term: Term.current)).first.schedule;
    // Same slot but next semester: no clash.
    final next = Schedule(
      subjectId: busy.subjectId,
      teacherId: busy.teacherId,
      roomId: busy.roomId,
      sectionId: busy.sectionId,
      day: busy.day,
      start: busy.start,
      end: busy.end,
      semester: '2nd Semester',
    );
    expect(await app.conflictsFor(next), isEmpty);
    await app.saveSchedule(next);
    expect((await app.conflicts()).length, 3);
    expect(
      await app.usedTerms(),
      contains(const Term('2nd Semester', '2026-2027')),
    );
  });

  test('CRUD: add, edit and delete a subject', () async {
    final id = await app.saveSubject(
      const Subject(code: 'CPAR', name: 'Contemporary Arts'),
    );
    expect((await app.subjects()).any((s) => s.code == 'CPAR'), isTrue);

    await app.saveSubject(
      Subject(
        id: id,
        code: 'CPAR',
        name: 'Contemporary Philippine Arts',
        department: 'MAPEH',
      ),
    );
    final saved = (await app.subjects()).firstWhere((s) => s.id == id);
    expect(saved.name, 'Contemporary Philippine Arts');
    expect(saved.department, 'MAPEH');

    await app.deleteSubject(id);
    expect((await app.subjects()).any((s) => s.id == id), isFalse);
  });

  test('duplicate subject codes and room numbers are rejected', () async {
    expect(
      () => app.saveSubject(const Subject(code: 'genmath', name: 'Copy')),
      throwsA(isA<ValidationException>()),
    );
    expect(
      () => app.saveRoom(const Room(number: 'a101')),
      throwsA(isA<ValidationException>()),
    );
  });

  test('deleting a teacher also removes their schedules', () async {
    final maria = (await app.teachers()).firstWhere(
      (t) => t.name == 'Maria Santos',
    );
    expect(await app.scheduleCount('teacher_id', maria.id!), greaterThan(0));
    await app.deleteTeacher(maria.id!);
    expect(await app.scheduleCount('teacher_id', maria.id!), 0);
    expect(
      (await app.conflicts()).any((c) => c.type == ConflictType.teacher),
      isFalse,
    );
  });

  test('live check finds every kind of clash for a new class', () async {
    final busy = (await app.schedules(term: Term.current)).firstWhere(
      (s) =>
          s.subjectCode == 'GENMATH' &&
          s.day == 'Monday' &&
          s.sectionLabel.contains('STEM A'),
    );
    Schedule at(String start, String end) => Schedule(
      subjectId: busy.subjectId,
      teacherId: busy.teacherId,
      roomId: busy.roomId,
      sectionId: busy.sectionId,
      day: 'Monday',
      start: start,
      end: end,
    );
    final found = await app.conflictsFor(at('08:30', '09:30'));
    expect(found.map((c) => c.type), containsAll(ConflictType.values));

    // Back-to-back (ending exactly when another starts) is fine.
    expect(await app.conflictsFor(at('07:00', '07:30')), isEmpty);
    // Editing a schedule never conflicts with itself.
    expect(await app.conflictsFor(busy.schedule), isEmpty);
  });

  test('a MWF pattern saves one class per day', () async {
    final one = (await app.schedules(term: Term.current)).first.schedule;
    final base = Schedule(
      subjectId: one.subjectId,
      teacherId: one.teacherId,
      roomId: one.roomId,
      sectionId: one.sectionId,
      day: 'Monday',
      start: '17:00',
      end: '18:00',
    );
    await app.saveSchedules([
      for (final d in kDayChoices['MWF']!) base.copyWith(day: d),
    ]);
    final added = (await app.schedules(term: Term.current))
        .where((s) => s.start == '17:00');
    expect(added.map((s) => s.day).toSet(), {'Monday', 'Wednesday', 'Friday'});
  });

  test('end time must be after start time', () async {
    final s = (await app.schedules()).first.schedule;
    expect(
      () => app.saveSchedule(
        Schedule(
          subjectId: s.subjectId,
          teacherId: s.teacherId,
          roomId: s.roomId,
          sectionId: s.sectionId,
          day: 'Friday',
          start: '10:00',
          end: '09:00',
        ),
      ),
      throwsA(isA<ValidationException>()),
    );
  });
}
