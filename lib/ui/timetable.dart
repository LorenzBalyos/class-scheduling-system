import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models.dart';
import 'common.dart';

// Block details
typedef BlockDetails = List<String> Function(ScheduleView s);

// Overlap lanes
Map<int, (int, int)> layoutLanes(List<ScheduleView> dayClasses) {
  final sorted = [...dayClasses]..sort((a, b) => a.start.compareTo(b.start));
  final result = <int, (int, int)>{};
  var group = <ScheduleView>[];
  var groupEnd = 0;
  void flush() {
    final laneEnds = <int>[];
    final lanes = <int, int>{};
    for (final s in group) {
      var lane = laneEnds.indexWhere((end) => end <= toMinutes(s.start));
      if (lane == -1) {
        lane = laneEnds.length;
        laneEnds.add(0);
      }
      laneEnds[lane] = toMinutes(s.end);
      lanes[s.id] = lane;
    }
    for (final s in group) {
      result[s.id] = (lanes[s.id]!, laneEnds.length);
    }
    group = [];
  }

  for (final s in sorted) {
    if (group.isNotEmpty && toMinutes(s.start) >= groupEnd) flush();
    group.add(s);
    groupEnd = math.max(groupEnd, toMinutes(s.end));
  }
  if (group.isNotEmpty) flush();
  return result;
}

// Hour range
(int, int) hourRange(List<ScheduleView> classes) {
  var first = 7, last = 17;
  for (final s in classes) {
    first = math.min(first, toMinutes(s.start) ~/ 60);
    last = math.max(last, (toMinutes(s.end) + 59) ~/ 60);
  }
  return (first, last);
}

class Timetable extends StatelessWidget {
  const Timetable({
    super.key,
    required this.classes,
    required this.details,
    this.conflicted = const {},
  });

  final List<ScheduleView> classes;
  final BlockDetails details;
  final Set<int> conflicted;

  static const _hourHeight = 64.0;
  static const _timeColumn = 64.0;
  static const _header = 36.0;

  @override
  Widget build(BuildContext context) {
    final (first, last) = hourRange(classes);
    final hours = last - first;
    return LayoutBuilder(
      builder: (context, c) {
        final width = math.max(c.maxWidth, 760.0);
        final dayWidth = (width - _timeColumn) / kDays.length;
        final height = _header + hours * _hourHeight;
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(
            width: width,
            height: height,
            child: Stack(
              children: [
                // Grid lines
                for (var h = 0; h <= hours; h++)
                  Positioned(
                    left: _timeColumn,
                    right: 0,
                    top: _header + h * _hourHeight,
                    child: Container(height: 1, color: AppColors.line),
                  ),
                for (var d = 0; d <= kDays.length; d++)
                  Positioned(
                    top: 0,
                    bottom: 0,
                    left: _timeColumn + d * dayWidth,
                    child: Container(width: 1, color: AppColors.line),
                  ),
                // Hour labels
                for (var h = 0; h < hours; h++)
                  Positioned(
                    left: 0,
                    width: _timeColumn - 8,
                    top: _header + h * _hourHeight - 7,
                    child: Text(
                      formatTime(
                        '${(first + h).toString().padLeft(2, '0')}:00',
                      ),
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.muted,
                      ),
                    ),
                  ),
                // Day headers
                for (final (i, day) in kDays.indexed)
                  Positioned(
                    left: _timeColumn + i * dayWidth,
                    width: dayWidth,
                    top: 0,
                    height: _header,
                    child: Center(
                      child: Text(
                        day,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                  ),
                // Class blocks
                for (final (i, day) in kDays.indexed)
                  ...() {
                    final dayClasses = classes
                        .where((s) => s.day == day)
                        .toList();
                    final lanes = layoutLanes(dayClasses);
                    return [
                      for (final s in dayClasses)
                        () {
                          final (lane, count) = lanes[s.id]!;
                          final laneWidth = (dayWidth - 6) / count;
                          final top =
                              _header +
                              (toMinutes(s.start) - first * 60) /
                                  60 *
                                  _hourHeight;
                          final h = s.minutes / 60 * _hourHeight;
                          return Positioned(
                            left:
                                _timeColumn +
                                i * dayWidth +
                                3 +
                                lane * laneWidth,
                            width: laneWidth - 2,
                            top: top + 1,
                            height: h - 2,
                            child: _Block(
                              s: s,
                              details: details(s),
                              conflict: conflicted.contains(s.id),
                            ),
                          );
                        }(),
                    ];
                  }(),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Block extends StatelessWidget {
  const _Block({
    required this.s,
    required this.details,
    required this.conflict,
  });
  final ScheduleView s;
  final List<String> details;
  final bool conflict;

  @override
  Widget build(BuildContext context) {
    final color = subjectColor(s.subjectCode);
    return Tooltip(
      message:
          '${s.subjectCode} – ${s.subjectName}\n${s.teacherName}\n'
          'Room ${s.roomNumber} · ${s.sectionLabel}\n${s.day} ${s.timeRange}',
      child: Container(
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(12),
          border: conflict
              ? Border.all(color: AppColors.danger, width: 1.5)
              : null,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(11),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(width: 4, color: color),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(5, 4, 4, 2),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              s.subjectCode,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 12,
                                color: color,
                              ),
                            ),
                          ),
                          if (conflict)
                            const Icon(
                              Icons.warning_amber_rounded,
                              size: 14,
                              color: AppColors.danger,
                            ),
                        ],
                      ),
                      for (final d in details)
                        Text(
                          d,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.ink,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Week board (day columns)
class WeekBoard extends StatelessWidget {
  const WeekBoard({
    super.key,
    required this.classes,
    required this.details,
    this.conflicted = const {},
  });

  final List<ScheduleView> classes;
  final BlockDetails details;
  final Set<int> conflicted;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final width = math.max(c.maxWidth, 900.0);
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(
            width: width,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final (d, day) in kDays.indexed)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: _DayColumn(
                        index: d,
                        day: day,
                        classes: [
                          for (final s in classes)
                            if (s.day == day) s,
                        ]..sort((a, b) => a.start.compareTo(b.start)),
                        details: details,
                        conflicted: conflicted,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _DayColumn extends StatelessWidget {
  const _DayColumn({
    required this.index,
    required this.day,
    required this.classes,
    required this.details,
    required this.conflicted,
  });
  final int index;
  final String day;
  final List<ScheduleView> classes;
  final BlockDetails details;
  final Set<int> conflicted;

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now().weekday == index + 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Day header
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            gradient: today ? AppColors.gradient : null,
            color: today ? null : AppColors.surfaceHigh,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  day,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                    color: today ? AppColors.charcoal : AppColors.ink,
                  ),
                ),
              ),
              if (classes.isNotEmpty)
                Text(
                  '${classes.length}',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                    color: today ? AppColors.charcoal : AppColors.muted,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        if (classes.isEmpty)
          const Padding(
            padding: EdgeInsets.only(left: 12, top: 4),
            child: Text('—', style: TextStyle(color: AppColors.muted)),
          )
        else
          for (final (i, s) in classes.indexed)
            _ClassCard(
              s: s,
              delay: Duration(milliseconds: 60 * index + 70 * i),
              lines: details(s),
              conflict: conflicted.contains(s.id),
            ),
      ],
    );
  }
}

// Class card (slides in)
class _ClassCard extends StatelessWidget {
  const _ClassCard({
    required this.s,
    required this.delay,
    required this.lines,
    required this.conflict,
  });
  final ScheduleView s;
  final Duration delay;
  final List<String> lines;
  final bool conflict;

  @override
  Widget build(BuildContext context) {
    final color = conflict ? AppColors.danger : subjectColor(s.subjectCode);
    final total = delay + const Duration(milliseconds: 450);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: total,
      curve: Interval(
        delay.inMilliseconds / total.inMilliseconds,
        1,
        curve: Curves.easeOutBack,
      ),
      builder: (_, t, child) => Opacity(
        opacity: t.clamp(0, 1),
        child: Transform.translate(
          offset: Offset(0, 18 * (1 - t)),
          child: child,
        ),
      ),
      child: Tooltip(
        message:
            '${s.subjectCode} – ${s.subjectName}\n${s.timeRange}\n${s.teacherName} · Room ${s.roomNumber}',
        child: Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(16),
            border: Border(left: BorderSide(color: color, width: 4)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: '${s.subjectCode} ',
                      style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    TextSpan(text: s.subjectName),
                  ],
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                s.timeRange,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                lines.join(' · '),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: AppColors.muted, fontSize: 11),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
