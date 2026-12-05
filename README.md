# 📅 Class Scheduling System

A system that manages **subjects, teachers, rooms, sections and class schedules**, stores everything in a **SQLite database**, and **automatically detects teacher, room and section conflicts**. Built with **Flutter**; it runs in the browser, on Windows and on Android.

**Live demo:** _add your Vercel link here_

![Dashboard](docs/screenshots/dashboard.png)

| Create schedule (conflict blocked) | Conflicts | Reports |
|---|---|---|
| ![Schedules](docs/screenshots/schedules.png) | ![Conflicts](docs/screenshots/conflicts.png) | ![Reports](docs/screenshots/reports.png) |

| Teachers | Subjects | Rooms |
|---|---|---|
| ![Teachers](docs/screenshots/teachers.png) | ![Subjects](docs/screenshots/subjects.png) | ![Rooms](docs/screenshots/rooms.png) |

## Requirements checklist

| Requirement | Where |
|---|---|
| **Subject Management:** add, edit, delete, view | *Subjects* page: table + *Subject Details* side panel, department / units filters |
| **Teacher Management:** add, edit, delete, view | *Teachers* page: title (Prof.), department, schedule, teaching load in units, view timetable, assign a class |
| **Room Management:** add, edit, delete, view | *Rooms* page: live status (Available / In Use / Maintenance), location, utilization donut |
| **Schedule assignment:** subject, teacher, room, section, day, time | *Schedules → Create Class Schedule*: single day or MWF / TTh / MW / ThF, semester and school year |
| **Store all records in a database** | SQLite tables with foreign keys (`lib/db/database.dart`) |
| **Conflict detection:** teacher, room, section | SQL queries; checked live while you fill in the form, **saving is blocked** while a conflict exists, plus a *Conflicts* page and dashboard alerts |
| **Search schedules** | Search box (code, subject, teacher, room, section, day) |
| **Filter by teacher, room, subject or section** (and day) | Filter dropdowns on the *Schedules* page |
| **Teacher / Room / Section Schedule Reports** | *Reports* page: Class Schedule, Instructor Load, Room Utilization and Section Schedule reports, filtered by term, instructor, room or section |
| **Printable schedule** | *Print*, *Export PDF* and *Export PDF (All)*: real PDFs (A4 landscape) with weekly grid and signature lines; *Preview Report* shows the PDF in the app |

Every schedule record shows the required fields: **Subject Code, Subject Name, Teacher Name, Room Number, Grade Level/Section, Day, Start Time, End Time.**

## How conflict detection works

Two classes **conflict** when they are on the **same day**, their **times overlap**, and they share a **teacher**, a **room** or a **section**.

Times are stored as `"HH:MM"` text, so the overlap test is a direct SQL comparison:

```sql
-- Teacher conflicts (room and section use room_id / section_id instead)
SELECT a.id, b.id
FROM schedules a
JOIN schedules b ON a.id < b.id
WHERE a.day = b.day
  AND a.start_time < b.end_time
  AND b.start_time < a.end_time      -- the time ranges overlap
  AND a.teacher_id = b.teacher_id;
```

Classes only clash within the **same semester and school year**. Back-to-back classes (one ends at 9:00, the next starts at 9:00) are **not** conflicts. While creating or editing a schedule, the form checks the database as you choose and shows *"No conflicts"* or a **CONFLICT DETECTED** banner listing exactly what clashes; *Validate & Save* refuses to save until it is resolved. For a day pattern such as MWF, every day is checked and all classes are saved together in one transaction.

The sample data contains 3 deliberate conflicts so the *Conflicts* page and dashboard alerts have something to show; they are highlighted in red everywhere.

## Database

```
subjects   (id, code UNIQUE, name, units, department, description)
teachers   (id, title, name, department, email)          -- title = "Prof."
rooms      (id, number UNIQUE, building, floor, capacity, type, status)
sections   (id, grade_level, name, adviser, students, UNIQUE(grade_level, name))
schedules  (id, subject_id → subjects, teacher_id → teachers,
            room_id → rooms, section_id → sections,
            day, start_time, end_time, semester, school_year,
            CHECK(start_time < end_time))
```

Deleting a subject, teacher, room or section also deletes the schedules that use it (`ON DELETE CASCADE`); the app warns you how many first.

| Platform | Where the data is saved |
|---|---|
| Web (Chrome, Edge…) | SQLite compiled to WebAssembly, saved in the browser (IndexedDB) |
| Windows | `class_scheduler.db` file (SQLite via FFI) |
| Android | `class_scheduler.db` file (sqflite) |

The app starts with a **sample Senior High School** for *1st Semester, SY 2026-2027*: 14 subjects (including P.E), 12 teachers (all *Prof.*), 10 rooms in **Building A** (A101–A204), **Building B** (B301–B306, labs) and the **Covered Court**, 5 sections, and 52 classes Monday to **Saturday**. It includes **3 deliberate conflicts** for demonstration. Use **Data → Load sample data / Clear all data** in the sidebar to reset.

## Run it

```bash
flutter pub get
flutter run -d chrome      # or: -d windows, or an Android device
flutter test               # 11 tests: SQL, CRUD, conflicts, terms, UI flow, PDF
```

## Deploy to Vercel

`vercel.json` downloads Flutter during the build and serves `build/web`.
Push to GitHub → on **vercel.com** choose **Add New → Project** → import the repo → **Deploy**.

## Tech

Flutter 3.47 · Poppins (OFL) · SQLite (`sqflite`, `sqflite_common_ffi`, `sqflite_common_ffi_web`) · PDF (`pdf`, `printing`)

## Author

**John Lorence Valios**, BSIT
