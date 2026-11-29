/// Nombres estables de tablas y columnas para el esquema SQLite local.
///
/// Mantenerlos centralizados evita errores tipográficos al construir consultas
/// y al convertir modelos a mapas.
class DatabaseConstants {
  DatabaseConstants._();

  static const String usersTable = 'users';
  static const String reportsTable = 'problem_reports';

  // Columnas de usuarios.
  static const String id = 'id';
  static const String email = 'email';
  static const String passwordHash = 'password_hash';
  static const String salt = 'salt';
  static const String role = 'role';
  static const String createdAt = 'created_at';
  static const String updatedAt = 'updated_at';
  static const String isActive = 'is_active';

  // Columnas de reportes.
  static const String userId = 'user_id';
  static const String reporterType = 'reporter_type';
  static const String title = 'title';
  static const String description = 'description';
  static const String location = 'location';
  static const String category = 'category';
  static const String urgency = 'urgency';
  static const String status = 'status';
  static const String imagePath = 'image_path';
  static const String aiAnalysis = 'ai_analysis';
}
