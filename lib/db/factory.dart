// Picks the right SQLite engine for the platform:
//  * Web      → SQLite compiled to WebAssembly, saved in the browser (IndexedDB)
//  * Windows  → SQLite via FFI, saved as a .db file
//  * Android  → the sqflite plugin, saved as a .db file
export 'factory_io.dart' if (dart.library.js_interop) 'factory_web.dart';
