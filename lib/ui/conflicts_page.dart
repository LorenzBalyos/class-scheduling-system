import 'package:flutter/material.dart';

import '../models.dart';
import '../state.dart';
import 'common.dart';
import 'kit.dart';
import 'motion.dart';
import '../nav.dart';

IconData conflictIcon(ConflictType t) => switch (t) {
  ConflictType.teacher => Icons.face_rounded,
  ConflictType.room => Icons.meeting_room_rounded,
  ConflictType.section => Icons.groups_rounded,
};

/// Every teacher, room and section conflict, found by the database.
class ConflictsPage extends StatefulWidget {
  const ConflictsPage({super.key});

  @override
  State<ConflictsPage> createState() => _ConflictsPageState();
}

class _ConflictsPageState extends State<ConflictsPage> {
  ConflictType? _type;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final all = app.conflicts;
        final shown = _type == null
            ? all
            : all.where((c) => c.type == _type).toList();
        return PageScaffold(
          title: 'Conflicts',
          subtitle: all.isEmpty
              ? 'Automatic check of teacher, room and section double-bookings'
              : '${all.length} conflict${all.length == 1 ? '' : 's'} need attention',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ChoiceChip(
                    label: Text('All (${all.length})'),
                    selected: _type == null,
                    onSelected: (_) => setState(() => _type = null),
                  ),
                  for (final t in ConflictType.values)
                    ChoiceChip(
                      avatar: Icon(conflictIcon(t), size: 18),
                      label: Text(
                        '${t.label}s (${all.where((c) => c.type == t).length})',
                      ),
                      selected: _type == t,
                      onSelected: (_) => setState(() => _type = t),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              Expanded(
                child: shown.isEmpty
                    ? Panel(
                        child: EmptyState(
                          icon: Icons.verified_outlined,
                          title: all.isEmpty
                              ? 'No conflicts 🎉'
                              : 'None of this type',
                          message: all.isEmpty
                              ? 'Every teacher, room and section is booked only once at a time.'
                              : '',
                        ),
                      )
                    : ListView.separated(
                        itemCount: shown.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (_, i) => PopIn(
                          delay: PopIn.stagger(i, stepMs: 90),
                          child: _ConflictCard(shown[i]),
                        ),
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ConflictCard extends StatelessWidget {
  const _ConflictCard(this.c);
  final Conflict c;

  @override
  Widget build(BuildContext context) {
    final narrow = MediaQuery.sizeOf(context).width < 760;
    final tiles = [
      Expanded(child: _Side(c.a)),
      const SizedBox(width: 12, height: 12),
      Expanded(child: _Side(c.b)),
    ];
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: bubbleDecoration(
        border: AppColors.danger.withValues(alpha: 0.4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Heartbeat(
                child: Container(
                  width: 46,
                  height: 46,
                  decoration: const BoxDecoration(
                    color: AppColors.danger,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(conflictIcon(c.type), color: AppColors.charcoal),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      c.type.label,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                    Text(
                      '${c.sharedWith} · ${c.a.day} · overlap ${c.overlap}',
                      style: const TextStyle(color: AppColors.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (narrow)
            Column(
              children: [_Side(c.a), const SizedBox(height: 10), _Side(c.b)],
            )
          else
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: tiles),
        ],
      ),
    );
  }
}

class _Side extends StatelessWidget {
  const _Side(this.s);
  final ScheduleView s;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceHigh,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Tag(s.subjectCode, color: subjectColor(s.subjectCode)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        s.subjectName,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '${s.teacherName} · Room ${s.roomNumber}',
                  style: const TextStyle(fontSize: 13),
                ),
                Text(
                  '${s.sectionLabel} · ${s.day} ${s.timeRange}',
                  style: const TextStyle(fontSize: 13, color: AppColors.muted),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Edit this class',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => app.go(AppPage.schedules, draft: s.schedule),
          ),
        ],
      ),
    );
  }
}
