import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../models.dart';
import '../ui/timetable.dart' show hourRange, layoutLanes;

const _navy = PdfColor.fromInt(0xFF2C2B30);
const _coral = PdfColor.fromInt(0xFFF58F7C);
const _grey = PdfColor.fromInt(0xFF6B7280);
const _line = PdfColor.fromInt(0xFFD1D5DB);

/// Soft block colors for the printed timetable (same idea as the app).
const _palette = [
  PdfColor.fromInt(0xFFDBEAFE),
  PdfColor.fromInt(0xFFD1FAE5),
  PdfColor.fromInt(0xFFFEF3C7),
  PdfColor.fromInt(0xFFEDE9FE),
  PdfColor.fromInt(0xFFFCE7F3),
  PdfColor.fromInt(0xFFCCFBF1),
  PdfColor.fromInt(0xFFFFEDD5),
  PdfColor.fromInt(0xFFE0E7FF),
  PdfColor.fromInt(0xFFECFCCB),
  PdfColor.fromInt(0xFFFEE2E2),
  PdfColor.fromInt(0xFFCFFAFE),
  PdfColor.fromInt(0xFFF3E8FF),
];

PdfColor _colorFor(String code) {
  var h = 0;
  for (final c in code.codeUnits) {
    h = (h * 31 + c) & 0x7fffffff;
  }
  return _palette[h % _palette.length];
}

String _two(int n) => n.toString().padLeft(2, '0');

String _stamp(DateTime t) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
  return '${months[t.month - 1]} ${t.day}, ${t.year} ${_two(h)}:${_two(t.minute)} ${t.hour < 12 ? 'AM' : 'PM'}';
}

/// One report inside a PDF: a heading, a row of key figures, an optional
/// summary table, and the classes it covers (as a weekly grid and a list).
class PdfSection {
  const PdfSection({
    required this.title,
    required this.subtitle,
    this.metrics = const [],
    this.summaryHeaders = const [],
    this.summaryRows = const [],
    this.classes = const [],
    this.withGrid = false,
    this.withClassList = true,
  });

  final String title;
  final String subtitle;
  final List<(String, String)> metrics;
  final List<String> summaryHeaders;
  final List<List<String>> summaryRows;
  final List<ScheduleView> classes;
  final bool withGrid;
  final bool withClassList;
}

/// Builds a printable schedule report (A4 landscape) with a single section.
Future<Uint8List> buildScheduleReport({
  required String title,
  required String subtitle,
  required List<ScheduleView> classes,
  Set<int> conflicted = const {},
  bool withGrid = true,
  DateTime? now,
}) {
  final hours = classes.fold(0, (s, c) => s + c.minutes) / 60;
  return buildReportPdf(
    title,
    [
      PdfSection(
        title: title,
        subtitle: subtitle,
        classes: classes,
        withGrid: withGrid,
        metrics: [
          ('Classes', '${classes.length}'),
          ('Hours / week', hours.toStringAsFixed(1)),
        ],
      ),
    ],
    conflicted: conflicted,
    now: now,
  );
}

/// Builds a PDF with one or more report sections, each starting a new page.
Future<Uint8List> buildReportPdf(
  String docTitle,
  List<PdfSection> sections, {
  Set<int> conflicted = const {},
  String term = '',
  DateTime? now,
}) async {
  // Roboto prints every character (ñ, –, ·…), unlike the built-in fonts.
  final regular = pw.Font.ttf(
    await rootBundle.load('assets/fonts/Roboto-Regular.ttf'),
  );
  final bold = pw.Font.ttf(
    await rootBundle.load('assets/fonts/Roboto-Bold.ttf'),
  );
  final doc = pw.Document(
    title: docTitle,
    author: 'Class Scheduling System',
    theme: pw.ThemeData.withFont(base: regular, bold: bold),
  );
  final generated = _stamp(now ?? DateTime.now());

  for (final sec in sections) {
    pw.Widget header(pw.Context ctx) => pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          children: [
            pw.Expanded(
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'CLASS SCHEDULING SYSTEM',
                    style: const pw.TextStyle(
                      fontSize: 8,
                      color: _grey,
                      letterSpacing: 1.5,
                    ),
                  ),
                  pw.SizedBox(height: 2),
                  pw.Text(
                    sec.title,
                    style: pw.TextStyle(
                      fontSize: 18,
                      fontWeight: pw.FontWeight.bold,
                      color: _navy,
                    ),
                  ),
                  pw.Text(
                    sec.subtitle,
                    style: const pw.TextStyle(fontSize: 10, color: _grey),
                  ),
                ],
              ),
            ),
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                if (term.isNotEmpty)
                  pw.Text(
                    term,
                    style: pw.TextStyle(
                      fontSize: 10,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                pw.Text(
                  'Generated $generated',
                  style: const pw.TextStyle(fontSize: 8, color: _grey),
                ),
              ],
            ),
          ],
        ),
        pw.SizedBox(height: 6),
        pw.Divider(color: _coral, thickness: 2),
        pw.SizedBox(height: 6),
      ],
    );

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.all(28),
        header: header,
        footer: (ctx) => pw.Align(
          alignment: pw.Alignment.centerRight,
          child: pw.Text(
            'Page ${ctx.pageNumber} of ${ctx.pagesCount}',
            style: const pw.TextStyle(fontSize: 8, color: _grey),
          ),
        ),
        build: (ctx) => [
          if (sec.metrics.isNotEmpty) ...[
            pw.Row(
              children: [
                for (final (label, value) in sec.metrics)
                  pw.Expanded(
                    child: pw.Container(
                      margin: const pw.EdgeInsets.only(right: 8),
                      padding: const pw.EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: pw.BoxDecoration(
                        color: const PdfColor.fromInt(0xFFFDF0F2),
                        borderRadius: pw.BorderRadius.circular(8),
                        border: pw.Border.all(
                          color: const PdfColor.fromInt(0xFFF2C4CE),
                        ),
                      ),
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(
                            label,
                            style: const pw.TextStyle(
                              fontSize: 8,
                              color: _grey,
                            ),
                          ),
                          pw.Text(
                            value,
                            style: pw.TextStyle(
                              fontSize: 14,
                              fontWeight: pw.FontWeight.bold,
                              color: _navy,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
            pw.SizedBox(height: 12),
          ],
          if (sec.summaryRows.isNotEmpty) ...[
            _summary(sec.summaryHeaders, sec.summaryRows),
            pw.SizedBox(height: 14),
          ],
          if (sec.withGrid && sec.classes.isNotEmpty) ...[
            _grid(sec.classes, conflicted),
            pw.SizedBox(height: 14),
          ],
          if (sec.withClassList) ...[
            _table(sec.classes, conflicted),
            if (sec.classes.isEmpty)
              pw.Padding(
                padding: const pw.EdgeInsets.all(20),
                child: pw.Text(
                  'No classes scheduled.',
                  style: const pw.TextStyle(color: _grey),
                ),
              ),
          ],
          pw.SizedBox(height: 18),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              _signature('Prepared by'),
              _signature('Checked by'),
              _signature('Approved by'),
            ],
          ),
        ],
      ),
    );
  }
  return doc.save();
}

pw.Widget _summary(List<String> headers, List<List<String>> rows) {
  return pw.TableHelper.fromTextArray(
    headers: headers,
    data: rows,
    headerStyle: pw.TextStyle(
      fontSize: 8.5,
      fontWeight: pw.FontWeight.bold,
      color: PdfColors.white,
    ),
    headerDecoration: const pw.BoxDecoration(color: _coral),
    cellStyle: const pw.TextStyle(fontSize: 8.5),
    cellHeight: 18,
    oddRowDecoration: const pw.BoxDecoration(
      color: PdfColor.fromInt(0xFFF3F4F6),
    ),
    border: null,
    cellAlignments: {
      for (var i = 0; i < headers.length; i++) i: pw.Alignment.centerLeft,
    },
  );
}

pw.Widget _signature(String label) => pw.Column(
  children: [
    pw.SizedBox(height: 24),
    pw.Container(width: 170, height: 0.7, color: PdfColors.black),
    pw.SizedBox(height: 3),
    pw.Text(label, style: const pw.TextStyle(fontSize: 9, color: _grey)),
  ],
);

/// Weekly timetable drawn with positioned boxes.
pw.Widget _grid(List<ScheduleView> classes, Set<int> conflicted) {
  const width = 785.0, timeCol = 46.0, head = 18.0, hourH = 26.0;
  final (first, last) = hourRange(classes);
  final hours = last - first;
  final dayW = (width - timeCol) / kDays.length;

  final children = <pw.Widget>[
    for (var h = 0; h <= hours; h++)
      pw.Positioned(
        left: timeCol,
        top: head + h * hourH,
        child: pw.Container(width: width - timeCol, height: 0.5, color: _line),
      ),
    for (var d = 0; d <= kDays.length; d++)
      pw.Positioned(
        left: timeCol + d * dayW,
        top: 0,
        child: pw.Container(
          width: 0.5,
          height: head + hours * hourH,
          color: _line,
        ),
      ),
    for (var h = 0; h < hours; h++)
      pw.Positioned(
        left: 0,
        top: head + h * hourH - 4,
        child: pw.SizedBox(
          width: timeCol - 4,
          child: pw.Text(
            formatTime('${_two(first + h)}:00'),
            textAlign: pw.TextAlign.right,
            style: const pw.TextStyle(fontSize: 7, color: _grey),
          ),
        ),
      ),
    for (final (i, day) in kDays.indexed)
      pw.Positioned(
        left: timeCol + i * dayW,
        top: 3,
        child: pw.SizedBox(
          width: dayW,
          child: pw.Text(
            day,
            textAlign: pw.TextAlign.center,
            style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
          ),
        ),
      ),
  ];

  for (final (i, day) in kDays.indexed) {
    final dayClasses = classes.where((s) => s.day == day).toList();
    final lanes = layoutLanes(dayClasses);
    for (final s in dayClasses) {
      final (lane, count) = lanes[s.id]!;
      final laneW = (dayW - 4) / count;
      final top = head + (toMinutes(s.start) - first * 60) / 60 * hourH;
      final h = s.minutes / 60 * hourH;
      final conflict = conflicted.contains(s.id);
      children.add(
        pw.Positioned(
          left: timeCol + i * dayW + 2 + lane * laneW,
          top: top + 0.5,
          child: pw.Container(
            width: laneW - 1,
            height: h - 1,
            padding: const pw.EdgeInsets.all(2),
            decoration: pw.BoxDecoration(
              color: _colorFor(s.subjectCode),
              border: pw.Border.all(
                color: conflict ? PdfColors.red : _line,
                width: conflict ? 1.2 : 0.5,
              ),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  '${conflict ? '! ' : ''}${s.subjectCode}',
                  maxLines: 1,
                  style: pw.TextStyle(
                    fontSize: 7,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                if (h > 20)
                  pw.Text(
                    '${s.roomNumber} · ${s.sectionLabel}',
                    maxLines: 1,
                    style: const pw.TextStyle(fontSize: 6),
                  ),
                if (h > 30)
                  pw.Text(
                    s.teacherName,
                    maxLines: 1,
                    style: const pw.TextStyle(fontSize: 6),
                  ),
              ],
            ),
          ),
        ),
      );
    }
  }

  return pw.SizedBox(
    width: width,
    height: head + hours * hourH,
    child: pw.Stack(children: children),
  );
}

/// Detailed list with every required schedule field.
pw.Widget _table(List<ScheduleView> classes, Set<int> conflicted) {
  return pw.TableHelper.fromTextArray(
    headers: const [
      'Subject Code',
      'Subject Name',
      'Teacher Name',
      'Room No.',
      'Grade Level / Section',
      'Day',
      'Start Time',
      'End Time',
    ],
    data: [
      for (final s in classes)
        [
          '${conflicted.contains(s.id) ? '! ' : ''}${s.subjectCode}',
          s.subjectName,
          s.teacherName,
          s.roomNumber,
          s.sectionLabel,
          s.day,
          formatTime(s.start),
          formatTime(s.end),
        ],
    ],
    headerStyle: pw.TextStyle(
      fontSize: 8.5,
      fontWeight: pw.FontWeight.bold,
      color: PdfColors.white,
    ),
    headerDecoration: const pw.BoxDecoration(color: _navy),
    cellStyle: const pw.TextStyle(fontSize: 8.5),
    cellHeight: 18,
    oddRowDecoration: const pw.BoxDecoration(
      color: PdfColor.fromInt(0xFFF3F4F6),
    ),
    border: null,
    cellAlignments: {for (var i = 0; i < 8; i++) i: pw.Alignment.centerLeft},
  );
}
