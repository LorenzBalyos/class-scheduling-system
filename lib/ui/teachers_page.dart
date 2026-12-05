import 'package:flutter/material.dart';

import '../models.dart';
import '../nav.dart';
import '../state.dart';
import 'common.dart';
import 'kit.dart';
import 'motion.dart';
import 'timetable.dart';

/// Delete with a warning about how many classes go with it.
Future<void> confirmAndDelete(
  BuildContext context, {
  required String what,
  required String column,
  required int id,
  required Future<void> Function() delete,
}) async {
  final count = await app.db.scheduleCount(column, id);
  if (!context.mounted) return;
  final ok = await confirmDialog(
    context,
    title: 'Delete $what?',
    message: count == 0
        ? 'This cannot be undone.'
        : '$count class${count == 1 ? '' : 'es'} using it will also be deleted. '
              'This cannot be undone.',
  );
  if (!ok) return;
  await app.run((_) => delete());
  if (context.mounted) showSnack(context, 'Deleted $what.');
}

class TeachersPage extends StatefulWidget {
  const TeachersPage({super.key});

  @override
  State<TeachersPage> createState() => _TeachersPageState();
}

class _TeachersPageState extends State<TeachersPage> {
  static const _perPage = 5;
  String _query = '';
  String? _dept;
  int _page = 0;

  @override
  void initState() {
    super.initState();
    if (app.pendingAction == 'add') {
      app.pendingAction = null;
      WidgetsBinding.instance.addPostFrameCallback((_) => _openForm(null));
    }
  }

  void _openForm(Teacher? t) =>
      showBubbleDialog(context, (_) => TeacherForm(t));

  void _view(Teacher t) {
    final classes = app.classesOfTeacher(t.id!);
    showBubbleDialog(
      context,
      (context) => Dialog(
        insetPadding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1000),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Avatar(initials(t.name), size: 52),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            t.displayName,
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            '${t.department} · ${classes.length} classes · '
                            '${app.unitsOf(t.id!)} units · '
                            '${app.hoursOfTeacher(t.id!).toStringAsFixed(1)} hrs/week',
                            style: const TextStyle(color: AppColors.muted),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Flexible(
                  child: SingleChildScrollView(
                    child: Timetable(
                      classes: classes,
                      details: (s) => [s.sectionLabel, 'Room ${s.roomNumber}'],
                      conflicted: app.conflictedIds,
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
        final q = _query.toLowerCase();
        final rows = app.teachers
            .where(
              (t) =>
                  (_dept == null || t.department == _dept) &&
                  (q.isEmpty ||
                      '${t.displayName} ${t.department} ${t.email}'
                          .toLowerCase()
                          .contains(q)),
            )
            .toList();
        final pages = (rows.length / _perPage).ceil();
        final page = _page.clamp(0, pages == 0 ? 0 : pages - 1);
        final shown = rows.skip(page * _perPage).take(_perPage).toList();
        final depts = {for (final t in app.teachers) t.department}.toList()
          ..sort();
        final maxUnits = app.teachers.fold(
          1,
          (m, t) => app.unitsOf(t.id!) > m ? app.unitsOf(t.id!) : m,
        );

        return PageScaffold(
          title: 'Teachers',
          subtitle: 'Add, edit and manage teachers and their teaching load.',
          actions: [
            BubbleButton(
              key: const Key('add_Teachers'),
              label: 'Add Teacher',
              icon: Icons.person_add_alt_1_rounded,
              onPressed: () => _openForm(null),
            ),
          ],
          child: Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    SearchBox(
                      hint: 'Search teachers…',
                      width: 320,
                      onChanged: (v) => setState(() {
                        _query = v;
                        _page = 0;
                      }),
                    ),
                    FilterBox<String>(
                      label: 'Department',
                      allLabel: 'All departments',
                      value: _dept,
                      items: [for (final d in depts) (d, d)],
                      onChanged: (v) => setState(() {
                        _dept = v;
                        _page = 0;
                      }),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: SingleChildScrollView(
                    child: BubbleTable(
                      pageKey: '$page$_query$_dept',
                      columns: const [
                        Col('Teacher', flex: 4),
                        Col('Department', flex: 3),
                        Col('Schedule', flex: 4),
                        Col('Teaching load', flex: 3),
                        Col('Actions', flex: 3),
                      ],
                      empty: const EmptyState(
                        icon: Icons.face_rounded,
                        title: 'No teachers found',
                      ),
                      rows: [for (final t in shown) _row(t, maxUnits)],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Pager(
                  page: page,
                  perPage: _perPage,
                  total: rows.length,
                  noun: 'teachers',
                  onPage: (p) => setState(() => _page = p),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Row2 _row(Teacher t, int maxUnits) {
    final summary = app.scheduleSummary(app.classesOfTeacher(t.id!));
    final units = app.unitsOf(t.id!);
    return Row2(key: ValueKey('teacher_${t.id}'), [
      Row(
        children: [
          Avatar(initials(t.name)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t.displayName,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                if (t.email.isNotEmpty)
                  Text(
                    t.email,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 11.5,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
      Text(t.department.isEmpty ? '—' : t.department),
      summary == null
          ? const Text(
              'No classes yet',
              style: TextStyle(color: AppColors.muted),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  summary.$1,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                Text(
                  summary.$2,
                  style: const TextStyle(color: AppColors.muted, fontSize: 12),
                ),
              ],
            ),
      SizedBox(
        width: 150,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$units units',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 5),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: units / maxUnits),
                duration: const Duration(milliseconds: 900),
                curve: Curves.easeOutCubic,
                builder: (_, v, _) => LinearProgressIndicator(
                  value: v,
                  minHeight: 6,
                  backgroundColor: Colors.white.withValues(alpha: 0.07),
                  color: AppColors.coral,
                ),
              ),
            ),
          ],
        ),
      ),
      Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SquareIconButton(
            icon: Icons.visibility_rounded,
            tooltip: 'View schedule',
            onTap: () => _view(t),
          ),
          SquareIconButton(
            icon: Icons.edit_rounded,
            tooltip: 'Edit',
            onTap: () => _openForm(t),
          ),
          SquareIconButton(
            icon: Icons.person_add_alt_1_rounded,
            tooltip: 'Assign a class',
            color: AppColors.coral,
            onTap: () => app.go(
              AppPage.schedules,
              draft: Schedule(
                subjectId: -1,
                teacherId: t.id!,
                roomId: -1,
                sectionId: -1,
                day: 'Monday',
                start: '08:00',
                end: '09:00',
                semester: app.term.semester,
                schoolYear: app.term.schoolYear,
              ),
            ),
          ),
          SquareIconButton(
            icon: Icons.delete_rounded,
            tooltip: 'Delete',
            color: AppColors.danger,
            onTap: () => confirmAndDelete(
              context,
              what: t.displayName,
              column: 'teacher_id',
              id: t.id!,
              delete: () => app.db.deleteTeacher(t.id!),
            ),
          ),
        ],
      ),
    ]);
  }
}

class TeacherForm extends StatefulWidget {
  const TeacherForm(this.teacher, {super.key});
  final Teacher? teacher;
  @override
  State<TeacherForm> createState() => _TeacherFormState();
}

class _TeacherFormState extends State<TeacherForm> {
  late String _title = widget.teacher?.title ?? 'Prof.';
  late final _name = TextEditingController(text: widget.teacher?.name);
  late String? _dept = widget.teacher?.department.isEmpty ?? true
      ? null
      : widget.teacher!.department;
  late final _email = TextEditingController(text: widget.teacher?.email);

  @override
  Widget build(BuildContext context) {
    final depts = {...kDepartments, ?_dept}.toList();
    return FormDialog(
      title: widget.teacher == null ? 'Add Teacher' : 'Edit Teacher',
      icon: Icons.face_rounded,
      fields: [
        Row(
          children: [
            SizedBox(
              width: 120,
              child: dropdown<String>(
                label: 'Title',
                value: _title,
                items: [for (final t in kTitles) (t, t)],
                onChanged: (v) => _title = v ?? _title,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: textField(
                _name,
                'Full name',
                key: const Key('teacher_name'),
              ),
            ),
          ],
        ),
        dropdown<String>(
          label: 'Department',
          value: _dept,
          items: [for (final d in depts) (d, d)],
          onChanged: (v) => _dept = v,
        ),
        textField(
          _email,
          'Email',
          required: false,
          keyboard: TextInputType.emailAddress,
          validate: (v) => v.isEmpty || RegExp(r'^\S+@\S+\.\S+$').hasMatch(v)
              ? null
              : 'Enter a valid email',
        ),
      ],
      onSave: () => app.run(
        (db) => db.saveTeacher(
          Teacher(
            id: widget.teacher?.id,
            title: _title,
            name: _name.text,
            department: _dept ?? '',
            email: _email.text,
          ),
        ),
      ),
    );
  }
}
