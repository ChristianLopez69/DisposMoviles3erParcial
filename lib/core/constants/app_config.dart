class AppConfig {
  AppConfig._();

  static const String appName = 'Campus Pulse';
  static const int databaseVersion = 1;
  static const String databaseName = 'campus_pulse.db';
  static const String reportImagesDirectory = 'report_images';
  static const int passwordSaltLengthBytes = 32;
  static const String routeBase = '/';

  static const String geminiBackendBaseUrl = String.fromEnvironment(
    'GEMINI_BACKEND_BASE_URL',
    defaultValue: '',
  );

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
