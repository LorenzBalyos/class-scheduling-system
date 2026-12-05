import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart' as mobile;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Returns the database factory and the path of the database file.
Future<(DatabaseFactory, String)> openFactory() async {
  final DatabaseFactory factory;
  if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
    sqfliteFfiInit();
    factory = databaseFactoryFfi;
  } else {
    factory = mobile.databaseFactory;
  }
  final dir = await factory.getDatabasesPath();
  return (factory, p.join(dir, 'class_scheduler.db'));
}
