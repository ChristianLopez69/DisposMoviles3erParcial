import 'dart:io';

import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Configura el factory correcto de SQLite para la plataforma actual.
///
/// En Windows, Linux y macOS se registra el factory FFI antes de llamar a
/// `openDatabase` o `getDatabasesPath`. Android e iOS conservan el factory
/// nativo que aporta el plugin `sqflite`.
void initializeDatabaseFactoryForCurrentPlatform() {
  if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }
}
