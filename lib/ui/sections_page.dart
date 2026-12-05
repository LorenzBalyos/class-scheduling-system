import 'package:flutter/material.dart';

import '../models.dart';
import '../state.dart';
import 'common.dart';
import 'kit.dart';
import 'motion.dart';
import 'teachers_page.dart' show confirmAndDelete;
import 'timetable.dart';

const kGradeLevels = [
  'Grade 7',
  'Grade 8',
  'Grade 9',
  'Grade 10',
  'Grade 11',
  'Grade 12',
  '1st Year',
  '2nd Year',
  '3rd Year',
  '4th Year',
];

class SectionsPage extends StatefulWidget {
  const SectionsPage({super.key});

  @override
  State<SectionsPage> createState() => _SectionsPageState();
}

class _SectionsPageState extends State<SectionsPage> {
  static const _perPage = 8;
  String _query = '';
  String? _grade;
  int _page = 0;
  int? _viewing;

  void _openForm(Section? s) =>
      showBubbleDialog(context, (_) => _SectionForm(s));

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final q = _query.toLowerCase();
        final rows = app.sections
            .where(
              (s) =>
                  (_grade == null || s.gradeLevel == _grade) &&
                  (q.isEmpty ||
                      '${s.label} ${s.adviser}'.toLowerCase().contains(q)),
            )
            .toList();
        final pages = (rows.length / _perPage).ceil();
        final page = _page.clamp(0, pages == 0 ? 0 : pages - 1);
        final shown = rows.skip(page * _perPage).take(_perPage).toList();
        final grades = {for (final s in app.sections) s.gradeLevel}.toList()
          ..sort();
        final viewing =
            app.sections.where((s) => s.id == _viewing).firstOrNull ??
            app.sections.firstOrNull;

        return PageScaffold(
          title: 'Sections',
          subtitle: 'Grade levels, sections, advisers and class sizes.',
          actions: [
            BubbleButton(
              key: const Key('add_Sections'),
              label: 'Add Section',
              icon: Icons.add_rounded,
              onPressed: () => _openForm(null),
            ),
          ],
          child: ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              SizedBox(
                height: 470,
                child: Panel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          SearchBox(
                            hint: 'Search sections or advisers…',
                            width: 320,
                            onChanged: (v) => setState(() {
                              _query = v;
                              _page = 0;
                            }),
                          ),
                          FilterBox<String>(
                            label: 'Grade level',
                            allLabel: 'All grade levels',
                            value: _grade,
                            items: [for (final g in grades) (g, g)],
                            onChanged: (v) => setState(() {
                              _grade = v;
                              _page = 0;
                            }),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Expanded(
                        child: SingleChildScrollView(
                          child: BubbleTable(
                            pageKey: '$page$_query$_grade',
                            columns: const [
                              Col('Grade level', flex: 2),
                              Col('Section', flex: 2),
                              Col('Adviser', flex: 3),
                              Col('Students', flex: 2),
                              Col('Classes / week', flex: 2),
                              Col('Actions', flex: 2),
                            ],
                            empty: const EmptyState(
                              icon: Icons.groups_rounded,
                              title: 'No sections found',
                            ),
                            rows: [
                              for (final s in shown)
                                Row2(
                                  key: ValueKey('section_${s.id}'),
                                  tint: s.id == viewing?.id
                                      ? AppColors.coral.withValues(alpha: 0.1)
                                      : null,
                                  [
                                    Tag(s.gradeLevel),
                                    Text(
                                      s.name,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    Text(s.adviser.isEmpty ? '—' : s.adviser),
                                    Text('${s.students}'),
                                    Text(
                                      '${app.schedules.where((x) => x.sectionId == s.id).length}',
                                    ),
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        SquareIconButton(
                                          key: Key('view_section_${s.id}'),
                                          icon:
                                              Icons.calendar_view_week_rounded,
                                          tooltip: 'View schedule',
                                          onTap: () =>
                                              setState(() => _viewing = s.id),
                                        ),
                                        SquareIconButton(
                                          icon: Icons.edit_rounded,
                                          tooltip: 'Edit',
                                          onTap: () => _openForm(s),
                                        ),
                                        SquareIconButton(
                                          icon: Icons.delete_rounded,
                                          tooltip: 'Delete',
                                          color: AppColors.danger,
                                          onTap: () => confirmAndDelete(
                                            context,
                                            what: s.label,
                                            column: 'section_id',
                                            id: s.id!,
                                            delete: () =>
                                                app.db.deleteSection(s.id!),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Pager(
                        page: page,
                        perPage: _perPage,
                        total: rows.length,
                        noun: 'sections',
                        onPage: (p) => setState(() => _page = p),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              if (viewing != null)
                PopIn(
                  delay: const Duration(milliseconds: 250),
                  child: _ScheduleBoard(
                    section: viewing,
                    onPick: (id) => setState(() => _viewing = id),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

// Section schedule board
class _ScheduleBoard extends StatelessWidget {
  const _ScheduleBoard({required this.section, required this.onPick});
  final Section section;
  final ValueChanged<int> onPick;

  @override
  Widget build(BuildContext context) {
    final classes = [
      for (final c in app.schedules)
        if (c.sectionId == section.id) c,
    ];
    final hours = classes.fold(0, (s, c) => s + c.minutes) / 60;
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 12,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.calendar_view_week_rounded,
                    color: AppColors.coral,
                  ),
                  const SizedBox(width: 10),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    child: Text(
                      'Section Schedule – ${section.label}',
                      key: ValueKey(section.id),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              Wrap(
                spacing: 8,
                children: [
                  Tag('${classes.length} classes'),
                  Tag(
                    '${hours.toStringAsFixed(1)} hrs / week',
                    color: AppColors.blush,
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Section picker
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final s in app.sections)
                ChoiceChip(
                  key: Key('pick_section_${s.id}'),
                  label: Text(s.label),
                  selected: s.id == section.id,
                  onSelected: (_) => onPick(s.id!),
                  showCheckmark: false,
                  selectedColor: AppColors.coral,
                  labelStyle: TextStyle(
                    color: s.id == section.id
                        ? AppColors.charcoal
                        : AppColors.ink,
                    fontWeight: FontWeight.w600,
                  ),
                  shape: const StadiumBorder(),
                ),
            ],
          ),
          const SizedBox(height: 16),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 350),
            transitionBuilder: (child, a) =>
                FadeTransition(opacity: a, child: child),
            layoutBuilder: (current, previous) => Stack(
              alignment: Alignment.topCenter,
              children: [...previous, ?current],
            ),
            child: WeekBoard(
              key: ValueKey(section.id),
              classes: classes,
              details: (s) => [s.teacherName, 'Room ${s.roomNumber}'],
              conflicted: app.conflictedIds,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionForm extends StatefulWidget {
  const _SectionForm(this.section);
  final Section? section;
  @override
  State<_SectionForm> createState() => _SectionFormState();
}

class _SectionFormState extends State<_SectionForm> {
  late String? _grade = widget.section?.gradeLevel;
  late final _name = TextEditingController(text: widget.section?.name);
  late final _adviser = TextEditingController(text: widget.section?.adviser);
  late final _students = TextEditingController(
    text: '${widget.section?.students ?? 40}',
  );

  @override
  Widget build(BuildContext context) {
    final grades = {...kGradeLevels, ?_grade}.toList();
    return FormDialog(
      title: widget.section == null ? 'Add Section' : 'Edit Section',
      icon: Icons.groups_rounded,
      fields: [
        dropdown<String>(
          key: const Key('section_grade'),
          label: 'Grade Level',
          value: _grade,
          items: [for (final g in grades) (g, g)],
          onChanged: (v) => _grade = v,
        ),
        textField(_name, 'Section Name', key: const Key('section_name')),
        textField(_adviser, 'Adviser', required: false),
        textField(
          _students,
          'Number of students',
          keyboard: TextInputType.number,
          validate: (v) =>
              (int.tryParse(v) ?? -1) >= 0 ? null : 'Enter a number',
        ),
      ],
      onSave: () => app.run(
        (db) => db.saveSection(
          Section(
            id: widget.section?.id,
            gradeLevel: _grade!,
            name: _name.text,
            adviser: _adviser.text,
            students: int.parse(_students.text.trim()),
          ),
        ),
      ),
    );
  }
}
