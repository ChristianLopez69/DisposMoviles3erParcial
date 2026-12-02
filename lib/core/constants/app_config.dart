/// Configuración general de la aplicación que puede ajustarse por entorno.
class AppConfig {
  AppConfig._();

  /// Nombre legible de la aplicación.
  static const String appName = 'Campus Pulse';

  /// Versión inicial del esquema local de SQLite.
  static const int databaseVersion = 1;

  /// Nombre del archivo SQLite creado en el directorio de bases de datos.
  static const String databaseName = 'campus_pulse.db';

  /// Carpeta privada donde se guardan las fotografías asociadas a reportes.
  static const String reportImagesDirectory = 'report_images';

  /// Longitud en bytes de la sal aleatoria de cada contraseña.
  static const int passwordSaltLengthBytes = 32;

  /// Prefijo reservado para las rutas de navegación de la aplicación.
  static const String routeBase = '/';

  /// URL base inyectada para el backend intermediario de análisis IA.
  ///
  /// Se configura por entorno con `--dart-define`; nunca se apunta Flutter
  /// directamente a un proveedor de IA ni se incluye una clave de proveedor.
  static const String geminiBackendBaseUrl = String.fromEnvironment(
    'GEMINI_BACKEND_BASE_URL',
    defaultValue: '',
  );

  /// Credenciales locales opcionales para seed del primer administrador.
  ///
  /// Deben entregarse mediante `--dart-define` en entornos controlados y no
  /// incluirse en el repositorio ni en builds distribuidos.
  static const String bootstrapAdminEmail = String.fromEnvironment(
    'BOOTSTRAP_ADMIN_EMAIL',
    defaultValue: 'admin@ucb.edu.bo',
  );
  static const String bootstrapAdminPassword = String.fromEnvironment(
    'BOOTSTRAP_ADMIN_PASSWORD',
    defaultValue: 'Admin1234',
  );

  static const String geminiApiKey = String.fromEnvironment(
    'GEMINI_API_KEY',
    defaultValue: '',
  );
}
