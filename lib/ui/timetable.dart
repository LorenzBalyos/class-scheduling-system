import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models.dart';
import 'common.dart';

/// What to show under the subject on each block (the "other" details,
/// depending on whose report it is).
typedef BlockDetails = List<String> Function(ScheduleView s);

/// Places overlapping classes side by side: returns (lane, laneCount).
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

/// First and last hour to draw, covering every class (at least 7 AM–5 PM).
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
                // Grid lines.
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
                // Hour labels.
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
                // Day headers.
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
                // Class blocks.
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
