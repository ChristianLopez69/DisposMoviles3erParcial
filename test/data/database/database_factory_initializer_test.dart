import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:proyectofinaxd/data/database/app_database.dart';
import 'package:proyectofinaxd/data/database/database_factory_initializer.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  test(
    'inicializa el factory FFI y abre el esquema SQLite en escritorio',
    () async {
      initializeDatabaseFactoryForCurrentPlatform();

      final temporaryDirectory = await Directory.systemTemp.createTemp(
        'campus-pulse-sqlite-',
      );
      final databaseFile = File(
        '${temporaryDirectory.path}${Platform.pathSeparator}test.db',
      );
      final appDatabase = AppDatabase(databasePath: databaseFile.path);
      addTearDown(() async {
        await appDatabase.close();
        await temporaryDirectory.delete(recursive: true);
      });

      final database = await appDatabase.initialize();
      final tables = await database.rawQuery(
        "SELECT name FROM sqlite_master WHERE type = 'table'",
      );
      final tableNames = tables.map((row) => row['name']).toSet();

      expect(databaseFactory, same(databaseFactoryFfi));
      expect(tableNames, contains('users'));
      expect(tableNames, contains('problem_reports'));
    },
    skip: !(Platform.isWindows || Platform.isLinux || Platform.isMacOS),
  );
}
