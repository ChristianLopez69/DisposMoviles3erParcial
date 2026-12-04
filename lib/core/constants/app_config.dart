/// Configuración global de la app.
///
/// Los valores sensibles (clave de Gemini y credenciales del ADMIN inicial)
/// NO se escriben aquí: se inyectan al compilar con
/// `flutter run --dart-define-from-file=env.json`.
/// `env.json` está en `.gitignore`; cada integrante crea el suyo copiando
/// `env.example.json`.
class AppConfig {
  AppConfig._();

  static const String appName = 'Campus Pulse';
  static const int databaseVersion = 1;
  static const String databaseName = 'campus_pulse.db';
  static const String reportImagesDirectory = 'report_images';
  static const int passwordSaltLengthBytes = 32;

  /// Clave de la API de Gemini (Google AI Studio).
  static const String geminiApiKey = String.fromEnvironment('GEMINI_API_KEY');

  /// Credenciales del ADMIN que se crea en la primera ejecución.
  /// Si están vacías no se crea ningún ADMIN.
  static const String bootstrapAdminEmail = String.fromEnvironment(
    'BOOTSTRAP_ADMIN_EMAIL',
  );
  static const String bootstrapAdminPassword = String.fromEnvironment(
    'BOOTSTRAP_ADMIN_PASSWORD',
  );
}
