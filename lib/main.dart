import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'core/constants/app_config.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_theme.dart';
import 'data/database/app_database.dart';
import 'data/database/bootstrap_admin_credentials.dart';
import 'data/database/database_factory_initializer.dart';
import 'routes/app_pages.dart';
import 'routes/initial_binding.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    // En Windows/Linux/macOS sqflite necesita el factory FFI antes de abrir
    // la base; en Android/iOS no hace nada.
    initializeDatabaseFactoryForCurrentPlatform();
    final database = AppDatabase();

    final adminEmail = AppConfig.bootstrapAdminEmail;
    final adminPassword = AppConfig.bootstrapAdminPassword;
    if (adminEmail.isNotEmpty != adminPassword.isNotEmpty) {
      throw StateError(
        'BOOTSTRAP_ADMIN_EMAIL y BOOTSTRAP_ADMIN_PASSWORD deben '
        'configurarse juntos para crear el ADMIN inicial.',
      );
    }

    final bootstrapAdmin = adminEmail.isEmpty
        ? null
        : BootstrapAdminCredentials(email: adminEmail, password: adminPassword);
    await database.initialize(bootstrapAdmin: bootstrapAdmin);
    if (bootstrapAdmin == null) {
      debugPrint(
        'ADMIN no provisionado: define BOOTSTRAP_ADMIN_EMAIL y '
        'BOOTSTRAP_ADMIN_PASSWORD en env.json.',
      );
    }

    runApp(CampusPulseApp(database: database));
  } catch (error, stackTrace) {
    debugPrint('No se pudo iniciar Campus Pulse: $error');
    debugPrintStack(stackTrace: stackTrace);
    runApp(StartupFailureApp(error: error));
  }
}

/// Configuración raíz de GetX, tema visual y binding global.
class CampusPulseApp extends StatelessWidget {
  const CampusPulseApp({required this.database, super.key});

  final AppDatabase database;

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      initialBinding: InitialBinding(database),
      initialRoute: AppPages.initial,
      getPages: AppPages.pages,
    );
  }
}

class StartupFailureApp extends StatelessWidget {
  const StartupFailureApp({required this.error, super.key});

  final Object error;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      theme: AppTheme.dark,
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const Text(
                        'STARTUP / ERROR',
                        style: TextStyle(
                          color: AppColors.coral,
                          fontFamily: 'monospace',
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'No se pudo iniciar la aplicación.',
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 21,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 12),
                      SelectableText(
                        error.toString(),
                        style: const TextStyle(color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
