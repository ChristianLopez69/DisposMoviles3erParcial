import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

import '../../core/constants/app_config.dart';
import '../../core/constants/app_roles.dart';
import '../../core/constants/database_constants.dart';
import '../../core/utils/password_hasher.dart';
import '../../models/user_model.dart';
import 'bootstrap_admin_credentials.dart';

class AppDatabase {
  AppDatabase({this.databasePath});
  final String? databasePath;
  Database? _database;
  Future<Database>? _openingDatabase;

  Future<Database> initialize({
    BootstrapAdminCredentials? bootstrapAdmin,
  }) async {
    final database = await _openDatabase();
    if (bootstrapAdmin != null) {
      await _seedAdminIfMissing(database, bootstrapAdmin);
    }
    return database;
  }

  Future<Database> get database => _openDatabase();
  Future<void> createUser(UserModel user) async {
    if (user.role != AppRoles.student) {
      throw ArgumentError.value(
        user.role,
        'user.role',
        'Las cuentas normales solo pueden tener el rol STUDENT.',
      );
    }
    await (await _openDatabase()).insert(
      DatabaseConstants.usersTable,
      user.toMap(),
    );
  }

  Future<void> close() async {
    final database = _database;
    if (database == null) return;

    await database.close();
    _database = null;
  }

  Future<Database> _openDatabase() async {
    if (_database != null) return _database!;

    final opening = _openingDatabase ??= _createDatabase();
    try {
      final database = await opening;
      _database = database;
      return database;
    } finally {
      if (identical(_openingDatabase, opening)) {
        _openingDatabase = null;
      }
    }
  }

  Future<Database> _createDatabase() async {
    final String resolvedPath;
    final configuredPath = databasePath;
    if (configuredPath != null) {
      resolvedPath = configuredPath;
    } else {
      final databasesDirectory = await getDatabasesPath();
      resolvedPath = path.join(databasesDirectory, AppConfig.databaseName);
    }

    return openDatabase(
      resolvedPath,
      version: AppConfig.databaseVersion,
      onConfigure: (database) async {
        await database.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (database, version) async {
        await _createSchema(database);
      },
      onUpgrade: _runMigrations,
    );
  }

  Future<void> _createSchema(Database database) async {
    await database.execute('''
      CREATE TABLE ${DatabaseConstants.usersTable} (
        -- Clave local que relaciona reportes con su propietario.
        ${DatabaseConstants.id} TEXT PRIMARY KEY NOT NULL,
        -- Identificador de inicio de sesión; se aplica unicidad, no formato.
        ${DatabaseConstants.email} TEXT NOT NULL UNIQUE,
        -- Digest SHA-256; no se almacena la contraseña en texto plano.
        ${DatabaseConstants.passwordHash} TEXT NOT NULL,
        -- Sal aleatoria individual usada para calcular el digest.
        ${DatabaseConstants.salt} TEXT NOT NULL,
        -- Permiso de acceso limitado a ADMIN o STUDENT.
        ${DatabaseConstants.role} TEXT NOT NULL
          CHECK (${DatabaseConstants.role} IN ('${AppRoles.admin}', '${AppRoles.student}')),
        -- Instante UTC en que se creó la cuenta.
        ${DatabaseConstants.createdAt} TEXT NOT NULL,
        -- Instante UTC de la última modificación de la cuenta.
        ${DatabaseConstants.updatedAt} TEXT NOT NULL,
        -- Indicador lógico para deshabilitar cuentas sin eliminarlas.
        ${DatabaseConstants.isActive} INTEGER NOT NULL DEFAULT 1
          CHECK (${DatabaseConstants.isActive} IN (0, 1))
      )
    ''');

    await database.execute('''
      CREATE TABLE ${DatabaseConstants.reportsTable} (
        -- Identificador local estable del reporte.
        ${DatabaseConstants.id} TEXT PRIMARY KEY NOT NULL,
        -- Cuenta propietaria; referencia users.id.
        ${DatabaseConstants.userId} TEXT NOT NULL,
        -- Perfil del reportante, independiente del rol de acceso.
        ${DatabaseConstants.reporterType} TEXT NOT NULL,
        -- Resumen breve visible en listados.
        ${DatabaseConstants.title} TEXT NOT NULL,
        -- Detalle del problema informado.
        ${DatabaseConstants.description} TEXT NOT NULL,
        -- Ubicación del incidente en el campus.
        ${DatabaseConstants.location} TEXT NOT NULL,
        -- Clasificación temática del problema.
        ${DatabaseConstants.category} TEXT NOT NULL,
        -- Nivel de prioridad asignado al problema.
        ${DatabaseConstants.urgency} TEXT NOT NULL,
        -- Estado actual en el flujo de atención.
        ${DatabaseConstants.status} TEXT NOT NULL,
        -- Ruta a la fotografía guardada en almacenamiento privado; puede ser null.
        ${DatabaseConstants.imagePath} TEXT,
        -- Campo opcional reservado para resultados de análisis posteriores.
        ${DatabaseConstants.aiAnalysis} TEXT,
        -- Instante UTC de creación del reporte.
        ${DatabaseConstants.createdAt} TEXT NOT NULL,
        -- Instante UTC de la última modificación del reporte.
        ${DatabaseConstants.updatedAt} TEXT NOT NULL,
        -- Si se elimina la cuenta, SQLite elimina sus reportes relacionados.
        FOREIGN KEY (${DatabaseConstants.userId})
          REFERENCES ${DatabaseConstants.usersTable} (${DatabaseConstants.id})
          ON UPDATE CASCADE
          ON DELETE CASCADE
      )
    ''');

    await database.execute(
      'CREATE INDEX idx_problem_reports_user_id '
      'ON ${DatabaseConstants.reportsTable} (${DatabaseConstants.userId})',
    );
    await database.execute(
      'CREATE INDEX idx_problem_reports_status '
      'ON ${DatabaseConstants.reportsTable} (${DatabaseConstants.status})',
    );
  }

  Future<void> _runMigrations(
    Database database,
    int oldVersion,
    int newVersion,
  ) async {
    for (var version = oldVersion + 1; version <= newVersion; version++) {
      switch (version) {
        case 1:
          await _createSchema(database);
        default:
          throw StateError(
            'No existe una migración SQLite registrada para la versión $version.',
          );
      }
    }
  }

  Future<void> _seedAdminIfMissing(
    Database database,
    BootstrapAdminCredentials credentials,
  ) async {
    await database.transaction((transaction) async {
      final existingAdmins = await transaction.query(
        DatabaseConstants.usersTable,
        columns: <String>[DatabaseConstants.id],
        where: '${DatabaseConstants.role} = ?',
        whereArgs: <Object?>[AppRoles.admin],
        limit: 1,
      );
      if (existingAdmins.isNotEmpty) return;

      final salt = PasswordHasher.generateSalt(
        lengthBytes: AppConfig.passwordSaltLengthBytes,
      );
      final passwordHash = PasswordHasher.hashPassword(
        credentials.password,
        salt,
      );
      final now = DateTime.now().toUtc();
      final admin = UserModel(
        id: _createLocalId(),
        email: credentials.email,
        passwordHash: passwordHash,
        salt: salt,
        role: AppRoles.admin,
        createdAt: now,
        updatedAt: now,
      );
      await transaction.insert(DatabaseConstants.usersTable, admin.toMap());
    });
  }

  String _createLocalId() {
    return '${DateTime.now().microsecondsSinceEpoch}-'
        '${PasswordHasher.generateSalt(lengthBytes: 8)}';
  }
}
