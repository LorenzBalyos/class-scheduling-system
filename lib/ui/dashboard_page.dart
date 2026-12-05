import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models.dart';
import '../nav.dart';
import '../state.dart';
import 'common.dart';
import 'kit.dart';
import 'motion.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final weekday = DateTime.now().weekday; // 1 = Monday … 7 = Sunday
        final today = weekday <= 6 ? kDays[weekday - 1] : null;
        final todays = today == null
            ? <ScheduleView>[]
            : app.schedules.where((s) => s.day == today).toList();
        final width = MediaQuery.sizeOf(context).width;
        final wide = width >= 1200;

        final stats = [
          (
            'Total Teachers',
            app.teachers.length,
            Icons.face_rounded,
            AppColors.coral,
            AppPage.teachers,
            '${app.teachers.where((t) => app.classesOfTeacher(t.id!).isNotEmpty).length} teaching this term',
          ),
          (
            'Total Rooms',
            app.rooms.length,
            Icons.meeting_room_rounded,
            AppColors.blush,
            AppPage.rooms,
            '${app.rooms.where((r) => r.status != 'Maintenance').length} ready for classes',
          ),
          (
            'Total Subjects',
            app.subjects.length,
            Icons.auto_stories_rounded,
            const Color(0xFFFFB38A),
            AppPage.subjects,
            '${app.subjects.fold(0, (s, x) => s + x.units)} units offered',
          ),
          (
            'Active Schedules',
            app.schedules.length,
            Icons.event_available_rounded,
            const Color(0xFF8FD3C0),
            AppPage.schedules,
            '${app.sections.length} sections this term',
          ),
        ];

        final alerts = _ConflictAlerts();
        final actions = const _QuickActions();

        return Padding(
          padding: EdgeInsets.fromLTRB(
            width < 700 ? 14 : 30,
            24,
            width < 700 ? 14 : 30,
            0,
          ),
          child: ListView(
            padding: const EdgeInsets.only(bottom: 28),
            children: [
              PopIn(from: const Offset(-24, 0), child: const _Header()),
              const SizedBox(height: 22),
              LayoutBuilder(
                builder: (context, c) {
                  final cols = c.maxWidth >= 1000
                      ? 4
                      : (c.maxWidth >= 520 ? 2 : 1);
                  final w = (c.maxWidth - (cols - 1) * 16) / cols;
                  return Wrap(
                    spacing: 16,
                    runSpacing: 16,
                    children: [
                      for (final (i, (label, value, icon, color, page, note))
                          in stats.indexed)
                        PopIn(
                          delay: PopIn.stagger(i, stepMs: 90),
                          child: SizedBox(
                            width: w,
                            child: _BigStat(
                              label: label,
                              value: value,
                              icon: icon,
                              color: color,
                              note: note,
                              onTap: () => app.go(page),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 18),
              if (wide)
                SizedBox(
                  height: 360,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        flex: 3,
                        child: PopIn(
                          delay: const Duration(milliseconds: 380),
                          child: alerts,
                        ),
                      ),
                      const SizedBox(width: 18),
                      Expanded(
                        flex: 2,
                        child: PopIn(
                          delay: const Duration(milliseconds: 460),
                          child: actions,
                        ),
                      ),
                    ],
                  ),
                )
              else ...[
                SizedBox(
                  height: 360,
                  child: PopIn(
                    delay: const Duration(milliseconds: 380),
                    child: alerts,
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  height: 330,
                  child: PopIn(
                    delay: const Duration(milliseconds: 460),
                    child: actions,
                  ),
                ),
              ],
              const SizedBox(height: 18),
              if (wide)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 3,
                      child: _TodayPanel(today: today, classes: todays),
                    ),
                    const SizedBox(width: 18),
                    const Expanded(flex: 2, child: _PerDayPanel()),
                  ],
                )
              else ...[
                _TodayPanel(today: today, classes: todays),
                const SizedBox(height: 18),
                const _PerDayPanel(),
              ],
            ],
          ),
        );
      },
    );
  }
}

/// "Welcome, Admin" with the term picker and the admin avatar.
class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    final h = DateTime.now().hour;
    final greeting = h < 12
        ? 'Good morning'
        : (h < 18 ? 'Good afternoon' : 'Good evening');
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 16,
      runSpacing: 14,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text.rich(
              TextSpan(
                text: 'Welcome, ',
                children: [
                  TextSpan(
                    text: 'Admin',
                    style: TextStyle(
                      foreground: Paint()
                        ..shader = AppColors.gradient.createShader(
                          const Rect.fromLTWH(0, 0, 160, 40),
                        ),
                    ),
                  ),
                ],
              ),
              style: const TextStyle(
                fontSize: 30,
                fontWeight: FontWeight.w800,
                height: 1.1,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '$greeting! Here is how the class schedule looks this term.',
              style: const TextStyle(color: AppColors.muted),
            ),
          ],
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.only(left: 14, right: 6),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: AppColors.blush.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.calendar_month_rounded,
                    color: AppColors.blush,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  DropdownButtonHideUnderline(
                    child: DropdownButton<Term>(
                      key: const Key('term_picker'),
                      value: app.term,
                      borderRadius: BorderRadius.circular(18),
                      dropdownColor: AppColors.surfaceHigh,
                      style: const TextStyle(
                        color: AppColors.ink,
                        fontFamily: 'Poppins',
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                      items: [
                        for (final t in Term.all)
                          DropdownMenuItem(value: t, child: Text(t.label)),
                      ],
                      onChanged: (t) {
                        if (t != null) app.setTerm(t);
                      },
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Admin', style: TextStyle(fontWeight: FontWeight.w700)),
                Text(
                  'Administrator',
                  style: TextStyle(color: AppColors.muted, fontSize: 11.5),
                ),
              ],
            ),
            const SizedBox(width: 10),
            const Avatar('A', size: 44),
          ],
        ),
      ],
    );
  }
}

/// Large stat bubble: icon, counting number, label and a small note.
class _BigStat extends StatelessWidget {
  const _BigStat({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    required this.note,
    required this.onTap,
  });
  final String label;
  final int value;
  final IconData icon;
  final Color color;
  final String note;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return HoverLift(
      onTap: onTap,
      glow: color,
      child: Container(
        height: 140,
        decoration: bubbleDecoration(),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            Positioned(
              right: -30,
              top: -30,
              child: _SpinningRing(color: color),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.16),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, color: color, size: 28),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.silver,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        CountUp(
                          value,
                          style: const TextStyle(
                            fontSize: 34,
                            fontWeight: FontWeight.w800,
                            height: 1.15,
                          ),
                        ),
                        Text(
                          note,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: color,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A dashed ring that slowly turns behind each stat.
class _SpinningRing extends StatefulWidget {
  const _SpinningRing({required this.color});
  final Color color;

  @override
  State<_SpinningRing> createState() => _SpinningRingState();
}

class _SpinningRingState extends State<_SpinningRing>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 14),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RotationTransition(
      turns: _c,
      child: CustomPaint(
        size: const Size.square(110),
        painter: _DashPainter(widget.color),
      ),
    );
  }
}

class _DashPainter extends CustomPainter {
  _DashPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withValues(alpha: 0.22)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 9
      ..strokeCap = StrokeCap.round;
    final rect = Offset.zero & size;
    for (var i = 0; i < 6; i++) {
      canvas.drawArc(
        rect.deflate(6),
        i * math.pi / 3,
        math.pi / 5,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_DashPainter old) => old.color != color;
}

class _ConflictAlerts extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final list = app.conflicts;
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                list.isEmpty
                    ? Icons.verified_rounded
                    : Icons.notification_important_rounded,
                color: list.isEmpty ? AppColors.success : AppColors.danger,
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Conflict Alerts',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
              ),
              if (list.isNotEmpty)
                Heartbeat(
                  child: Tag('${list.length} active', color: AppColors.danger),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (list.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 22),
              child: Row(
                children: [
                  DrawnCheck(size: 54),
                  SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      'No conflicts this term — every teacher, room and section is free when booked.',
                      style: TextStyle(color: AppColors.silver),
                    ),
                  ),
                ],
              ),
            )
          else
            for (final (i, c) in list.take(4).indexed)
              PopIn(
                delay: PopIn.stagger(i + 5, stepMs: 80),
                from: const Offset(30, 0),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.dangerSoft,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: AppColors.danger.withValues(alpha: 0.2),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          switch (c.type) {
                            ConflictType.teacher => Icons.face_rounded,
                            ConflictType.room => Icons.meeting_room_rounded,
                            ConflictType.section => Icons.groups_rounded,
                          },
                          color: AppColors.danger,
                          size: 19,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              c.summary,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13.5,
                              ),
                            ),
                            Text(
                              '${c.a.subjectCode} vs ${c.b.subjectCode} · overlap ${c.overlap}',
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.muted,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Tag(
                        c.type.label.split(' ').first,
                        color: AppColors.danger,
                      ),
                    ],
                  ),
                ),
              ),
          const Spacer(),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              key: const Key('view_all_conflicts'),
              onPressed: () => app.go(AppPage.conflicts),
              icon: const Icon(Icons.arrow_forward_rounded, size: 18),
              label: const Text('View All Conflicts'),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickActions extends StatelessWidget {
  const _QuickActions();

  @override
  Widget build(BuildContext context) {
    final items = [
      (
        'Create Schedule',
        Icons.edit_calendar_rounded,
        AppColors.coral,
        () => app.go(AppPage.schedules),
      ),
      (
        'Add Room',
        Icons.add_home_work_rounded,
        AppColors.blush,
        () => app.go(AppPage.rooms, action: 'add'),
      ),
      (
        'Add Subject',
        Icons.library_add_rounded,
        const Color(0xFFFFB38A),
        () => app.go(AppPage.subjects, action: 'add'),
      ),
      (
        'Add Teacher',
        Icons.person_add_alt_1_rounded,
        const Color(0xFF8FD3C0),
        () => app.go(AppPage.teachers, action: 'add'),
      ),
    ];
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Row(
            children: [
              Icon(Icons.flash_on_rounded, color: AppColors.blush),
              SizedBox(width: 10),
              Text(
                'Quick Actions',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Expanded(
            child: Column(
              children: [
                for (final row in [0, 2]) ...[
                  if (row > 0) const SizedBox(height: 12),
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final i in [row, row + 1]) ...[
                          if (i.isOdd) const SizedBox(width: 12),
                          Expanded(child: _tile(i, items[i])),
                        ],
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _tile(int i, (String, IconData, Color, VoidCallback) item) {
    final (label, icon, color, onTap) = item;
    return PopIn(
      delay: PopIn.stagger(i + 6, stepMs: 90),
      child: HoverLift(
        key: Key('quick_$i'),
        onTap: onTap,
        glow: color,
        radius: 24,
        child: Container(
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: color.withValues(alpha: 0.28)),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                child: Icon(icon, color: AppColors.charcoal),
              ),
              const SizedBox(height: 8),
              Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TodayPanel extends StatelessWidget {
  const _TodayPanel({required this.today, required this.classes});
  final String? today;
  final List<ScheduleView> classes;

  @override
  Widget build(BuildContext context) {
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.wb_sunny_rounded, color: AppColors.blush),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  today == null ? "Today's classes" : "Today · $today",
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => app.go(AppPage.schedules),
                child: const Text('All schedules →'),
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (classes.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 28),
              child: Center(
                child: Text(
                  today == null
                      ? 'No classes on Sunday. Rest up ☀'
                      : 'No classes today.',
                  style: const TextStyle(color: AppColors.muted),
                ),
              ),
            )
          else
            for (final (i, s) in classes.indexed)
              PopIn(
                delay: PopIn.stagger(i + 8),
                from: const Offset(30, 0),
                child: _TodayRow(s),
              ),
        ],
      ),
    );
  }
}

class _TodayRow extends StatelessWidget {
  const _TodayRow(this.s);
  final ScheduleView s;

  @override
  Widget build(BuildContext context) {
    final conflict = app.conflictedIds.contains(s.id);
    final color = subjectColor(s.subjectCode);
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: conflict ? AppColors.dangerSoft : AppColors.surfaceHigh,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 150,
            child: Text(
              s.timeRange,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${s.subjectCode} · ${s.subjectName}',
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                Text(
                  '${s.sectionLabel} · ${s.teacherName} · Room ${s.roomNumber}',
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppColors.muted, fontSize: 12),
                ),
              ],
            ),
          ),
          if (conflict) ...[
            const SizedBox(width: 8),
            const Heartbeat(child: Tag('Conflict', color: AppColors.danger)),
          ],
        ],
      ),
    );
  }
}

/// Bar chart of classes per day; bars grow in when shown.
class _PerDayPanel extends StatelessWidget {
  const _PerDayPanel();

  @override
  Widget build(BuildContext context) {
    final counts = [
      for (final d in kDays) app.schedules.where((s) => s.day == d).length,
    ];
    final maxCount = math.max(1, counts.fold(0, math.max));
    final busiest = counts.every((c) => c == 0)
        ? null
        : kDays[counts.indexOf(maxCount)];
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.bar_chart_rounded, color: AppColors.coral),
              SizedBox(width: 10),
              Text(
                'Classes per day',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
            ],
          ),
          if (busiest != null)
            Padding(
              padding: const EdgeInsets.only(top: 4, left: 34),
              child: Text(
                'Busiest: $busiest',
                style: const TextStyle(color: AppColors.muted, fontSize: 13),
              ),
            ),
          const SizedBox(height: 18),
          SizedBox(
            height: 196,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final (i, d) in kDays.indexed)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: counts[i] / maxCount),
                        duration: Duration(milliseconds: 900 + i * 120),
                        curve: Curves.easeOutBack,
                        builder: (_, v, _) => Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Text(
                              '${counts[i]}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Container(
                              height: math.max(6, 120 * v.clamp(0, 1.15)),
                              decoration: BoxDecoration(
                                gradient: d == busiest
                                    ? AppColors.gradient
                                    : LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: [
                                          AppColors.graphite,
                                          AppColors.surfaceHigh,
                                        ],
                                      ),
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              d.substring(0, 3),
                              style: const TextStyle(
                                color: AppColors.muted,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
