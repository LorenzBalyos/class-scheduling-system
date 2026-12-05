import 'package:class_scheduler/db/database.dart';
import 'package:class_scheduler/main.dart';
import 'package:class_scheduler/models.dart';
import 'package:class_scheduler/reports/pdf_report.dart';
import 'package:class_scheduler/state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Future<void> settle(WidgetTester t, [int frames = 20]) async {
  for (var i = 0; i < frames; i++) {
    await t.pump(const Duration(milliseconds: 50));
  }
}

/// Picks [text] from the dropdown with [key].
Future<void> choose(WidgetTester t, String key, String text) async {
  await t.ensureVisible(find.byKey(Key(key)));
  await settle(t, 4);
  await t.tap(find.byKey(Key(key)));
  await settle(t, 8);
  await t.tap(find.text(text).last);
  await settle(t, 12);
}

void main() {
  setUpAll(() async {
    sqfliteFfiInit();
    // The no-isolate factory works inside widget tests' fake clock.
    app = AppState(
      await AppDatabase.open(
        databaseFactoryFfiNoIsolate,
        path: inMemoryDatabasePath,
      ),
    );
    await app.reload();
  });

  testWidgets(
    'dashboard → quick add → schedule with conflict check → reports',
    (t) async {
      t.view.physicalSize = const Size(1600, 1000);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);

      await t.pumpWidget(const ClassSchedulerApp());
      await settle(t, 40);

      // Dashboard: stats, the three sample conflicts and quick actions.
      expect(find.text('Total Teachers'), findsOneWidget);
      expect(find.text('Conflict Alerts'), findsOneWidget);
      expect(find.text('3 active'), findsOneWidget);
      expect(find.text('Quick Actions'), findsOneWidget);

      // Quick action "Add Room" opens the Rooms page with the form.
      await t.tap(find.byKey(const Key('quick_1')));
      await settle(t, 40);
      expect(find.text('Add Room'), findsWidgets);
      await t.enterText(find.byKey(const Key('room_number')), 'a110');
      await t.tap(find.byKey(const Key('form_save')));
      await settle(t, 30);
      expect(app.rooms.any((r) => r.number == 'A110'), isTrue);

      // Schedules page: search narrows the existing schedule.
      await t.tap(find.byKey(const Key('nav_schedules')));
      await settle(t, 40);
      expect(find.text('All 52 schedules this term'), findsOneWidget);
      final grace = app.schedules
          .where((s) => s.teacherName == 'Prof. Grace Villanueva')
          .length;
      await t.enterText(find.byKey(const Key('schedule_search')), 'Grace');
      await settle(t);
      expect(find.text('Showing $grace of 52 schedules'), findsOneWidget);
      await t.enterText(find.byKey(const Key('schedule_search')), '');
      await settle(t);

      // A class that clashes with Prof. Maria Santos' Monday 7:30–9:00 GENMATH.
      await choose(t, 'f_subject', 'GENMATH – General Mathematics');
      await choose(t, 'f_teacher', 'Prof. Maria Santos');
      await choose(t, 'f_room', 'A110 · Building A, Floor 1');
      await choose(t, 'f_section', 'Grade 11 - ABM A');
      await choose(t, 'f_start', '8:00 AM');
      await settle(t, 20);
      expect(find.text('CONFLICT DETECTED'), findsOneWidget);

      // Saving is blocked.
      await t.tap(find.byKey(const Key('form_save')));
      await settle(t, 30);
      expect(app.schedules.length, 52);
      expect(find.text('CONFLICT DETECTED'), findsOneWidget);

      // Moving it to Saturday frees the slot, and it saves.
      await choose(t, 'f_day', 'Saturday');
      await settle(t, 20);
      expect(
        find.text('No conflicts — this time slot is free.'),
        findsOneWidget,
      );
      await t.tap(find.byKey(const Key('form_save')));
      await settle(t, 40);
      expect(app.schedules.length, 53);
      expect(app.conflicts.length, 3);
      expect(find.text('Saved 1 class.'), findsOneWidget);

      // Conflicts page still lists the three sample conflicts.
      await t.tap(find.byKey(const Key('nav_conflicts')));
      await settle(t, 40);
      expect(find.textContaining('Prof. Maria Santos'), findsWidgets);

      // Reports: four cards, pick Instructor Load.
      await t.tap(find.byKey(const Key('nav_reports')));
      await settle(t, 40);
      expect(find.text('Preview Report'), findsNWidgets(4));
      expect(find.text('Export PDF (All)'), findsOneWidget);
      await t.tap(find.byKey(const Key('report_instructorLoad')));
      await settle(t, 30);
      expect(find.text('Actions · Instructor Load Report'), findsOneWidget);
      expect(find.text('Prof. Grace Villanueva'), findsWidgets);

      // Subjects: add one from the side panel.
      await t.tap(find.byKey(const Key('nav_subjects')));
      await settle(t, 40);
      await t.tap(find.byKey(const Key('add_Subjects')));
      await settle(t, 20);
      await t.enterText(find.byKey(const Key('subject_code')), 'philo');
      await t.enterText(
        find.byKey(const Key('subject_name')),
        'Intro to Philosophy',
      );
      await t.tap(find.byKey(const Key('form_save')));
      await settle(t, 30);
      expect(app.subjects.any((s) => s.code == 'PHILO'), isTrue);
    },
  );

  testWidgets('every report exports to one PDF', (t) async {
    final bytes = (await t.runAsync(
      () => buildReportPdf(
        'All reports',
        [
          PdfSection(
            title: 'Class Schedule Report',
            subtitle: 'All',
            classes: app.schedules,
            metrics: const [('Total classes', '52')],
          ),
          PdfSection(
            title: 'Instructor Load Report',
            subtitle: 'Prof. Maria Santos',
            summaryHeaders: const ['Instructor', 'Units'],
            summaryRows: const [
              ['Prof. Maria Santos', '12'],
            ],
            classes: app.classesOfTeacher(app.teachers.first.id!),
            withGrid: true,
          ),
        ],
        conflicted: app.conflictedIds,
        term: app.term.label,
      ),
    ))!;
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    expect(bytes.length, greaterThan(5000));
  });

  test('formatting helpers', () {
    expect(formatTime('13:30'), '1:30 PM');
    expect(formatTime('00:00'), '12:00 AM');
    expect(kTimeSlots.first, '07:00');
  });
}
