import 'package:flutter/material.dart';

import '../db/database.dart';
import '../models.dart';
import '../state.dart';
import 'common.dart';
import 'kit.dart';
import 'motion.dart';
import 'teachers_page.dart' show confirmAndDelete;

class SubjectsPage extends StatefulWidget {
  const SubjectsPage({super.key});

  @override
  State<SubjectsPage> createState() => _SubjectsPageState();
}

class _SubjectsPageState extends State<SubjectsPage> {
  static const _perPage = 8;
  String _query = '';
  String? _dept;
  int? _units;
  int _page = 0;

  /// What the details panel shows: null = new subject.
  Subject? _editing;
  int _panelVersion = 0;

  @override
  void initState() {
    super.initState();
    if (app.pendingAction == 'add') {
      app.pendingAction = null;
      WidgetsBinding.instance.addPostFrameCallback((_) => _select(null));
    }
  }

  void _select(Subject? s) {
    final wide = MediaQuery.sizeOf(context).width >= 1200;
    if (!wide) {
      showBubbleDialog(context, (_) => _SubjectDialog(s));
      return;
    }
    setState(() {
      _editing = s;
      _panelVersion++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 1200;
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final q = _query.toLowerCase();
        final rows = app.subjects
            .where(
              (s) =>
                  (_dept == null || s.department == _dept) &&
                  (_units == null || s.units == _units) &&
                  (q.isEmpty ||
                      '${s.code} ${s.name} ${s.department}'
                          .toLowerCase()
                          .contains(q)),
            )
            .toList();
        final pages = (rows.length / _perPage).ceil();
        final page = _page.clamp(0, pages == 0 ? 0 : pages - 1);
        final shown = rows.skip(page * _perPage).take(_perPage).toList();
        final depts = {for (final s in app.subjects) s.department}.toList()
          ..sort();
        final unitOptions = {for (final s in app.subjects) s.units}.toList()
          ..sort();

        final table = Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  SearchBox(
                    hint: 'Search subjects…',
                    width: 260,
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
                  FilterBox<int>(
                    label: 'Units',
                    allLabel: 'All units',
                    width: 140,
                    value: _units,
                    items: [for (final u in unitOptions) (u, '$u units')],
                    onChanged: (v) => setState(() {
                      _units = v;
                      _page = 0;
                    }),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Expanded(
                child: SingleChildScrollView(
                  child: BubbleTable(
                    minWidth: 620,
                    pageKey: '$page$_query$_dept$_units',
                    columns: const [
                      Col('Code', flex: 2),
                      Col('Subject name', flex: 5),
                      Col('Units', flex: 1),
                      Col('Department', flex: 3),
                      Col('Actions', flex: 2),
                    ],
                    empty: const EmptyState(
                      icon: Icons.auto_stories_rounded,
                      title: 'No subjects found',
                    ),
                    rows: [
                      for (final s in shown)
                        Row2(
                          key: ValueKey('subject_${s.id}'),
                          tint: _editing?.id == s.id && wide
                              ? AppColors.coral.withValues(alpha: 0.12)
                              : null,
                          [
                            Tag(s.code, color: subjectColor(s.code)),
                            Text(
                              s.name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text('${s.units}'),
                            Text(s.department),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                SquareIconButton(
                                  key: Key('edit_subject_${s.code}'),
                                  icon: Icons.edit_rounded,
                                  tooltip: 'Edit',
                                  onTap: () => _select(s),
                                ),
                                SquareIconButton(
                                  icon: Icons.delete_rounded,
                                  tooltip: 'Delete',
                                  color: AppColors.danger,
                                  onTap: () => confirmAndDelete(
                                    context,
                                    what: '${s.code} – ${s.name}',
                                    column: 'subject_id',
                                    id: s.id!,
                                    delete: () async {
                                      await app.db.deleteSubject(s.id!);
                                      if (_editing?.id == s.id) _select(null);
                                    },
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
                noun: 'subjects',
                onPage: (p) => setState(() => _page = p),
              ),
            ],
          ),
        );

        return PageScaffold(
          title: 'Subjects',
          subtitle: 'Manage subjects used in class scheduling.',
          actions: [
            BubbleButton(
              key: const Key('add_Subjects'),
              label: 'Add Subject',
              icon: Icons.add_rounded,
              onPressed: () => _select(null),
            ),
          ],
          child: wide
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: table),
                    const SizedBox(width: 18),
                    SizedBox(
                      width: 340,
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 420),
                        transitionBuilder: (child, a) => FadeTransition(
                          opacity: a,
                          child: SlideTransition(
                            position:
                                Tween(
                                  begin: const Offset(0.15, 0),
                                  end: Offset.zero,
                                ).animate(
                                  CurvedAnimation(
                                    parent: a,
                                    curve: Curves.easeOutBack,
                                  ),
                                ),
                            child: child,
                          ),
                        ),
                        child: _DetailsPanel(
                          key: ValueKey(_panelVersion),
                          subject: _editing,
                          onDone: () => _select(null),
                        ),
                      ),
                    ),
                  ],
                )
              : table,
        );
      },
    );
  }
}

/// The "Subject Details" side panel (add or edit).
class _DetailsPanel extends StatefulWidget {
  const _DetailsPanel({super.key, required this.subject, required this.onDone});
  final Subject? subject;
  final VoidCallback onDone;

  @override
  State<_DetailsPanel> createState() => _DetailsPanelState();
}

class _DetailsPanelState extends State<_DetailsPanel> {
  final _form = GlobalKey<FormState>();
  late final _code = TextEditingController(text: widget.subject?.code);
  late final _name = TextEditingController(text: widget.subject?.name);
  late final _desc = TextEditingController(text: widget.subject?.description);
  late int _units = widget.subject?.units ?? 3;
  late String _dept = widget.subject?.department ?? 'General';
  String? _error;
  bool _saving = false;

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await app.run(
        (db) => db.saveSubject(
          Subject(
            id: widget.subject?.id,
            code: _code.text.toUpperCase(),
            name: _name.text,
            units: _units,
            department: _dept,
            description: _desc.text,
          ),
        ),
      );
      if (!mounted) return;
      showSnack(
        context,
        widget.subject == null ? 'Subject added.' : 'Changes saved.',
      );
      widget.onDone();
    } on ValidationException catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final depts = {...kDepartments, _dept}.toList();
    return Panel(
      padding: const EdgeInsets.all(22),
      child: Form(
        key: _form,
        child: ListView(
          children: [
            Row(
              children: [
                const Icon(Icons.auto_stories_rounded, color: AppColors.coral),
                const SizedBox(width: 10),
                Text(
                  widget.subject == null ? 'New Subject' : 'Subject Details',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            for (final (i, f) in [
              textField(_code, 'Subject Code', key: const Key('subject_code')),
              textField(_name, 'Subject Name', key: const Key('subject_name')),
              dropdown<int>(
                label: 'Credit Units',
                value: _units,
                items: [
                  for (var u = 1; u <= 6; u++)
                    (u, '$u unit${u == 1 ? '' : 's'}'),
                ],
                onChanged: (v) => _units = v ?? _units,
              ),
              dropdown<String>(
                label: 'Department / Category',
                value: _dept,
                items: [for (final d in depts) (d, d)],
                onChanged: (v) => _dept = v ?? _dept,
              ),
              textField(
                _desc,
                'Description (optional)',
                required: false,
                maxLines: 3,
              ),
            ].indexed) ...[
              PopIn(
                delay: PopIn.stagger(i, stepMs: 50),
                from: const Offset(16, 0),
                child: f,
              ),
              const SizedBox(height: 14),
            ],
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  _error!,
                  style: const TextStyle(
                    color: AppColors.danger,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            Row(
              children: [
                Expanded(
                  child: BubbleButton(
                    key: const Key('form_save'),
                    label: _saving ? 'Saving…' : 'Save Changes',
                    icon: Icons.save_rounded,
                    onPressed: _saving ? null : _save,
                  ),
                ),
                const SizedBox(width: 8),
                TextButton(
                  onPressed: widget.onDone,
                  child: const Text('Cancel'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Same form as a dialog, for narrow screens.
class _SubjectDialog extends StatefulWidget {
  const _SubjectDialog(this.subject);
  final Subject? subject;
  @override
  State<_SubjectDialog> createState() => _SubjectDialogState();
}

class _SubjectDialogState extends State<_SubjectDialog> {
  late final _code = TextEditingController(text: widget.subject?.code);
  late final _name = TextEditingController(text: widget.subject?.name);
  late final _desc = TextEditingController(text: widget.subject?.description);
  late int _units = widget.subject?.units ?? 3;
  late String _dept = widget.subject?.department ?? 'General';

  @override
  Widget build(BuildContext context) {
    final depts = {...kDepartments, _dept}.toList();
    return FormDialog(
      title: widget.subject == null ? 'Add Subject' : 'Edit Subject',
      icon: Icons.auto_stories_rounded,
      fields: [
        textField(_code, 'Subject Code', key: const Key('subject_code')),
        textField(_name, 'Subject Name', key: const Key('subject_name')),
        dropdown<int>(
          label: 'Credit Units',
          value: _units,
          items: [
            for (var u = 1; u <= 6; u++) (u, '$u unit${u == 1 ? '' : 's'}'),
          ],
          onChanged: (v) => _units = v ?? _units,
        ),
        dropdown<String>(
          label: 'Department / Category',
          value: _dept,
          items: [for (final d in depts) (d, d)],
          onChanged: (v) => _dept = v ?? _dept,
        ),
        textField(
          _desc,
          'Description (optional)',
          required: false,
          maxLines: 2,
        ),
      ],
      onSave: () => app.run(
        (db) => db.saveSubject(
          Subject(
            id: widget.subject?.id,
            code: _code.text.toUpperCase(),
            name: _name.text,
            units: _units,
            department: _dept,
            description: _desc.text,
          ),
        ),
      ),
    );
  }
}
