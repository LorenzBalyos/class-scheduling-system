// Class Scheduling System
// John Lorence Valios — BSIT
//
// Manages subjects, teachers, rooms, sections and class schedules in a
// SQLite database, and automatically detects teacher, room and section
// conflicts.

import 'package:flutter/material.dart';

import 'db/database.dart';
import 'db/factory.dart';
import 'state.dart';
import 'ui/common.dart';
import 'ui/shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final (factory, path) = await openFactory();
  app = AppState(await AppDatabase.open(factory, path: path));
  await app.reload();
  runApp(const ClassSchedulerApp());
}

class ClassSchedulerApp extends StatelessWidget {
  const ClassSchedulerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Class Scheduling System',
      debugShowCheckedModeBanner: false,
      theme: _theme(),
      home: const Shell(),
    );
  }
}

/// Dark, rounded ("bubbly") theme built on the charcoal / coral palette.
ThemeData _theme() {
  const radius = BorderRadius.all(Radius.circular(18));
  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    fontFamily: 'Poppins',
    colorScheme: const ColorScheme.dark(
      primary: AppColors.coral,
      onPrimary: AppColors.charcoal,
      secondary: AppColors.blush,
      onSecondary: AppColors.charcoal,
      surface: AppColors.surface,
      onSurface: AppColors.ink,
      error: AppColors.danger,
      outline: AppColors.graphite,
    ),
  );
  return base.copyWith(
    scaffoldBackgroundColor: Colors.transparent,
    canvasColor: AppColors.surfaceHigh,
    dividerColor: AppColors.line,
    textTheme: base.textTheme.apply(
      bodyColor: AppColors.ink,
      displayColor: AppColors.ink,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surfaceHigh,
      labelStyle: const TextStyle(color: AppColors.muted),
      floatingLabelStyle: const TextStyle(color: AppColors.coral),
      hintStyle: const TextStyle(color: AppColors.muted),
      border: const OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide.none,
      ),
      enabledBorder: const OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide.none,
      ),
      focusedBorder: const OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: AppColors.coral, width: 1.6),
      ),
      errorBorder: const OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: AppColors.danger),
      ),
    ),
    dialogTheme: const DialogThemeData(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(32)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.blush,
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.blush,
        side: const BorderSide(color: AppColors.graphite, width: 1.4),
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.coral,
        foregroundColor: AppColors.charcoal,
        shape: const StadiumBorder(),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: AppColors.surface,
      selectedColor: AppColors.coral,
      side: BorderSide.none,
      shape: const StadiumBorder(),
      labelStyle: const TextStyle(
        color: AppColors.ink,
        fontWeight: FontWeight.w600,
      ),
      secondaryLabelStyle: const TextStyle(
        color: AppColors.charcoal,
        fontWeight: FontWeight.w700,
      ),
      checkmarkColor: AppColors.charcoal,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        shape: const WidgetStatePropertyAll(StadiumBorder()),
        side: const WidgetStatePropertyAll(
          BorderSide(color: AppColors.graphite),
        ),
        backgroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? AppColors.coral
              : AppColors.surface,
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? AppColors.charcoal
              : AppColors.ink,
        ),
      ),
    ),
    dataTableTheme: DataTableThemeData(
      headingRowColor: const WidgetStatePropertyAll(Color(0x14FFFFFF)),
      headingTextStyle: const TextStyle(
        fontWeight: FontWeight.w700,
        color: AppColors.muted,
        fontSize: 12.5,
        fontFamily: 'Poppins',
      ),
      dataTextStyle: const TextStyle(
        color: AppColors.ink,
        fontSize: 13.5,
        fontFamily: 'Poppins',
      ),
      dividerThickness: 0.6,
      dataRowColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.hovered) ? const Color(0x0FFFFFFF) : null,
      ),
    ),
    popupMenuTheme: const PopupMenuThemeData(
      color: AppColors.surfaceHigh,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(18)),
      ),
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: AppColors.blush,
        borderRadius: BorderRadius.circular(12),
      ),
      textStyle: const TextStyle(
        color: AppColors.charcoal,
        fontSize: 12,
        fontFamily: 'Poppins',
      ),
    ),
    scrollbarTheme: const ScrollbarThemeData(
      thumbColor: WidgetStatePropertyAll(AppColors.graphite),
      radius: Radius.circular(10),
    ),
    iconTheme: const IconThemeData(color: AppColors.silver),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: AppColors.coral,
    ),
  );
}
