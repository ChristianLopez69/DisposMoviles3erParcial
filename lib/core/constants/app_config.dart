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
}
