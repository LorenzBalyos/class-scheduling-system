import 'package:flutter/material.dart';

/// The app's pages, in sidebar order. Pages from [rooms] on are grouped
/// under "Manage".
enum AppPage {
  dashboard('Dashboard', Icons.space_dashboard_rounded),
  schedules('Schedules', Icons.event_note_rounded),
  conflicts('Conflicts', Icons.bolt_rounded),
  reports('Reports', Icons.insert_chart_rounded),
  rooms('Rooms', Icons.meeting_room_rounded),
  subjects('Subjects', Icons.auto_stories_rounded),
  teachers('Teachers', Icons.face_rounded),
  sections('Sections', Icons.groups_rounded);

  const AppPage(this.label, this.icon);
  final String label;
  final IconData icon;
}
