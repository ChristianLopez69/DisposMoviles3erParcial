/// Roles de acceso persistidos en la tabla de usuarios.
class AppRoles {
  AppRoles._();

  /// Administrador creado exclusivamente por el bootstrap local.
  static const String admin = 'ADMIN';

  /// Perfil estándar para estudiantes, docentes y personal administrativo.
  static const String student = 'STUDENT';

  /// Valores admitidos por la columna `role` de SQLite.
  static const List<String> values = <String>[admin, student];
}

/// Tipos de persona que puede reportar un problema en el campus.
///
/// Estos valores describen al reportante y no conceden permisos de acceso.
class ReporterTypes {
  ReporterTypes._();

  static const String student = 'ESTUDIANTE';
  static const String teacher = 'DOCENTE';
  static const String administrative = 'ADMINISTRATIVO';
}
