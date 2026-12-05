import 'package:sqflite_common/sqlite_api.dart';

/// Sample Senior High School data (1st Semester, SY 2026-2027).
/// All names are fictional.
///
/// It contains exactly three deliberate conflicts so the detection module
/// can be demonstrated:
///  * Teacher: Prof. Maria Santos, Thursday 9:30–10:30 AM (two sections)
///  * Room:    Room A101, Tuesday 10:00–10:30 AM (two sections)
///  * Section: Grade 11 - STEM A, Wednesday 8:00–9:00 AM (two subjects)
Future<void> seedSampleData(DatabaseExecutor db) async {
  // Subjects
  final s = <String, int>{};
  for (final (code, name, units, dept) in const [
    ('GENMATH', 'General Mathematics', 3, 'Mathematics'),
    ('STATPROB', 'Statistics and Probability', 3, 'Mathematics'),
    ('ELS', 'Earth and Life Science', 3, 'Science'),
    ('PHYSCI', 'Physical Science', 3, 'Science'),
    ('GENCHEM', 'General Chemistry', 4, 'Science'),
    ('ORALCOM', 'Oral Communication', 3, 'English'),
    ('EAPP', 'English for Academic and Professional Purposes', 3, 'English'),
    ('KOMPAN', 'Komunikasyon at Pananaliksik', 3, 'Filipino'),
    (
      'UCSP',
      'Understanding Culture, Society and Politics',
      3,
      'Social Studies',
    ),
    ('P.E', 'Physical Education', 2, 'MAPEH'),
    ('CSS', 'Computer Systems Servicing', 4, 'ICT'),
    ('PROG', 'Computer Programming (Java)', 4, 'ICT'),
    ('FABM', 'Fundamentals of ABM', 3, 'Business'),
    ('ENTREP', 'Entrepreneurship', 3, 'Business'),
  ]) {
    s[code] = await db.insert('subjects', {
      'code': code,
      'name': name,
      'units': units,
      'department': dept,
      'description': '',
    });
  }

  // Teachers (all "Prof.")
  final t = <String, int>{};
  for (final (name, dept) in const [
    ('Maria Santos', 'Mathematics'),
    ('Paolo Navarro', 'Mathematics'),
    ('Jose Reyes', 'Science'),
    ('Kristine Dela Rosa', 'Science'),
    ('Ana Cruz', 'English'),
    ('Jerome Castillo', 'English'),
    ('Carlo Mendoza', 'Filipino'),
    ('Miguel Torres', 'Social Studies'),
    ('Liza Garcia', 'ICT'),
    ('Andrea Lim', 'ICT'),
    ('Ramon Bautista', 'Business'),
    ('Grace Villanueva', 'MAPEH'),
  ]) {
    final first = name.split(' ').first;
    final last = name.split(' ').last;
    t[first] = await db.insert('teachers', {
      'title': 'Prof.',
      'name': name,
      'department': dept,
      'email': '${first[0].toLowerCase()}${last.toLowerCase()}@school.edu.ph',
    });
  }

  // Rooms: Building A (lecture rooms), Building B (labs) and the Covered Court
  final r = <String, int>{};
  for (final (number, building, floor, capacity, type, status) in const [
    ('A101', 'Building A', 1, 45, 'Lecture', 'Available'),
    ('A102', 'Building A', 1, 45, 'Lecture', 'Available'),
    ('A105', 'Building A', 1, 40, 'Lecture', 'Available'),
    ('A201', 'Building A', 2, 45, 'Lecture', 'Available'),
    ('A204', 'Building A', 2, 40, 'Lecture', 'Available'),
    ('B301', 'Building B', 3, 35, 'Computer Lab', 'Available'),
    ('B302', 'Building B', 3, 40, 'Lecture', 'Available'),
    ('B305', 'Building B', 3, 30, 'Laboratory', 'Available'),
    ('B306', 'Building B', 3, 30, 'Laboratory', 'Maintenance'),
    ('Covered Court', 'Covered Court', 1, 200, 'Court', 'Available'),
  ]) {
    r[number] = await db.insert('rooms', {
      'number': number,
      'building': building,
      'floor': floor,
      'capacity': capacity,
      'type': type,
      'status': status,
    });
  }

  // Sections
  final sec = <String, int>{};
  for (final (key, grade, name, adviser, students) in const [
    ('STEM-A', 'Grade 11', 'STEM A', 'Prof. Maria Santos', 42),
    ('ABM-A', 'Grade 11', 'ABM A', 'Prof. Ramon Bautista', 38),
    ('HUMSS-A', 'Grade 12', 'HUMSS A', 'Prof. Carlo Mendoza', 40),
    ('ICT-A', 'Grade 12', 'ICT A', 'Prof. Liza Garcia', 35),
    ('STEM-B', 'Grade 12', 'STEM B', 'Prof. Kristine Dela Rosa', 41),
  ]) {
    sec[key] = await db.insert('sections', {
      'grade_level': grade,
      'name': name,
      'adviser': adviser,
      'students': students,
    });
  }

  // Schedules: (subject, teacher, room, section, day, start, end)
  for (final (subj, teacher, room, section, day, start, end) in const [
    // ── Monday
    ('GENMATH', 'Maria', 'A101', 'STEM-A', 'Monday', '07:30', '09:00'),
    ('ORALCOM', 'Ana', 'A102', 'ABM-A', 'Monday', '07:30', '09:00'),
    ('KOMPAN', 'Carlo', 'A201', 'HUMSS-A', 'Monday', '07:30', '09:00'),
    ('CSS', 'Liza', 'B301', 'ICT-A', 'Monday', '07:30', '10:30'),
    ('STATPROB', 'Paolo', 'A105', 'STEM-B', 'Monday', '07:30', '09:00'),
    ('ORALCOM', 'Ana', 'A101', 'STEM-A', 'Monday', '09:00', '10:30'),
    ('GENMATH', 'Maria', 'A102', 'ABM-A', 'Monday', '09:00', '10:30'),
    ('EAPP', 'Jerome', 'A201', 'HUMSS-A', 'Monday', '09:00', '10:30'),
    ('PHYSCI', 'Kristine', 'B305', 'STEM-B', 'Monday', '09:00', '10:30'),
    ('ELS', 'Jose', 'B305', 'STEM-A', 'Monday', '10:30', '12:00'),
    ('FABM', 'Ramon', 'A102', 'ABM-A', 'Monday', '10:30', '12:00'),
    ('STATPROB', 'Maria', 'A201', 'HUMSS-A', 'Monday', '10:30', '12:00'),
    ('EAPP', 'Jerome', 'B302', 'ICT-A', 'Monday', '10:30', '12:00'),
    ('UCSP', 'Miguel', 'A105', 'STEM-B', 'Monday', '10:30', '12:00'),
    ('PROG', 'Andrea', 'B301', 'ICT-A', 'Monday', '13:00', '15:00'),
    ('UCSP', 'Miguel', 'A101', 'STEM-A', 'Monday', '13:00', '14:30'),
    ('KOMPAN', 'Carlo', 'A102', 'ABM-A', 'Monday', '13:00', '14:30'),
    // ── Tuesday
    ('PHYSCI', 'Kristine', 'B305', 'HUMSS-A', 'Tuesday', '07:30', '09:00'),
    ('EAPP', 'Jerome', 'A105', 'STEM-B', 'Tuesday', '07:30', '09:00'),
    ('KOMPAN', 'Carlo', 'A101', 'STEM-A', 'Tuesday', '09:00', '10:30'),
    ('ENTREP', 'Ramon', 'A102', 'ABM-A', 'Tuesday', '09:00', '10:30'),
    ('STATPROB', 'Maria', 'B302', 'ICT-A', 'Tuesday', '10:30', '12:00'),
    ('ELS', 'Jose', 'B305', 'ABM-A', 'Tuesday', '10:30', '12:00'),
    ('UCSP', 'Miguel', 'A201', 'HUMSS-A', 'Tuesday', '13:00', '14:30'),
    // ⚠ Room conflict: A101 is used by STEM A until 10:30.
    ('ORALCOM', 'Ana', 'A101', 'HUMSS-A', 'Tuesday', '10:00', '11:30'),
    // ── Wednesday
    ('GENMATH', 'Maria', 'A101', 'STEM-A', 'Wednesday', '07:30', '09:00'),
    ('CSS', 'Liza', 'B301', 'ICT-A', 'Wednesday', '07:30', '10:30'),
    ('GENMATH', 'Maria', 'A102', 'ABM-A', 'Wednesday', '09:00', '10:30'),
    ('EAPP', 'Jerome', 'A201', 'HUMSS-A', 'Wednesday', '09:00', '10:30'),
    ('STATPROB', 'Paolo', 'A105', 'STEM-B', 'Wednesday', '09:00', '10:30'),
    ('KOMPAN', 'Carlo', 'A102', 'ABM-A', 'Wednesday', '10:30', '12:00'),
    ('GENCHEM', 'Kristine', 'B305', 'STEM-B', 'Wednesday', '10:30', '12:00'),
    ('P.E', 'Grace', 'Covered Court', 'STEM-B', 'Wednesday', '13:00', '15:00'),
    // ⚠ Section conflict: STEM A already has General Mathematics until 9:00.
    ('ORALCOM', 'Ana', 'A204', 'STEM-A', 'Wednesday', '08:00', '09:00'),
    // ── Thursday
    ('UCSP', 'Miguel', 'A105', 'STEM-B', 'Thursday', '07:30', '09:00'),
    ('CSS', 'Liza', 'B301', 'ICT-A', 'Thursday', '08:00', '11:00'),
    ('ELS', 'Jose', 'B305', 'STEM-A', 'Thursday', '08:00', '09:30'),
    ('STATPROB', 'Maria', 'A102', 'ABM-A', 'Thursday', '09:00', '10:30'),
    ('EAPP', 'Jerome', 'A105', 'STEM-B', 'Thursday', '09:00', '10:30'),
    ('FABM', 'Ramon', 'A102', 'ABM-A', 'Thursday', '13:00', '14:30'),
    // ⚠ Teacher conflict: Prof. Maria Santos is teaching ABM A until 10:30.
    ('STATPROB', 'Maria', 'A201', 'HUMSS-A', 'Thursday', '09:30', '11:00'),
    // ── Friday
    ('KOMPAN', 'Carlo', 'A201', 'HUMSS-A', 'Friday', '07:30', '09:00'),
    ('PHYSCI', 'Kristine', 'B305', 'STEM-B', 'Friday', '07:30', '09:00'),
    ('PROG', 'Andrea', 'B301', 'ICT-A', 'Friday', '09:00', '11:00'),
    ('ENTREP', 'Ramon', 'A102', 'ABM-A', 'Friday', '09:00', '10:30'),
    ('UCSP', 'Miguel', 'A101', 'STEM-A', 'Friday', '10:30', '12:00'),
    // ── Saturday
    ('P.E', 'Grace', 'Covered Court', 'STEM-A', 'Saturday', '08:00', '10:00'),
    ('PROG', 'Andrea', 'B301', 'ICT-A', 'Saturday', '08:00', '11:00'),
    ('GENCHEM', 'Kristine', 'B305', 'STEM-B', 'Saturday', '08:00', '10:00'),
    ('P.E', 'Grace', 'Covered Court', 'ABM-A', 'Saturday', '10:00', '12:00'),
    ('P.E', 'Grace', 'Covered Court', 'HUMSS-A', 'Saturday', '13:00', '15:00'),
    ('P.E', 'Grace', 'Covered Court', 'ICT-A', 'Saturday', '15:00', '17:00'),
  ]) {
    await db.insert('schedules', {
      'subject_id': s[subj],
      'teacher_id': t[teacher],
      'room_id': r[room],
      'section_id': sec[section],
      'day': day,
      'start_time': start,
      'end_time': end,
      'semester': '1st Semester',
      'school_year': '2026-2027',
    });
  }
}
