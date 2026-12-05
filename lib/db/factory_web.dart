import 'package:sqflite_common/sqlite_api.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

/// Returns the database factory and the name of the database.
Future<(DatabaseFactory, String)> openFactory() async =>
    (databaseFactoryFfiWeb, 'class_scheduler.db');
