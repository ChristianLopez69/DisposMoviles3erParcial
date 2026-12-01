import 'package:dio/dio.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import '../core/constants/app_config.dart';
import '../data/database/app_database.dart';
import '../data/local_storage/image_local_storage.dart';
import '../data/repositories/auth_repository.dart';
import '../data/repositories/report_repository.dart';
import '../services/auth_service.dart';
import '../services/gemini_backend_service.dart';
import '../services/image_service.dart';

/// Registra infraestructura compartida una vez antes de construir las rutas.
///
/// La instancia de SQLite llega ya abierta desde `main`; así los repositorios
/// usan exactamente la base inicializada y sembrada durante el arranque.
class InitialBinding extends Bindings {
  InitialBinding(this._database);

  final AppDatabase _database;

  @override
  void dependencies() {
    if (!Get.isRegistered<AppDatabase>()) {
      Get.put<AppDatabase>(_database, permanent: true);
    }

    Get.lazyPut<AuthRepository>(
      () => AuthRepository(Get.find<AppDatabase>()),
      fenix: true,
    );
    Get.lazyPut<ReportRepository>(
      () => ReportRepository(Get.find<AppDatabase>()),
      fenix: true,
    );
    // La sesión vive en memoria entre cambios de ruta; recrear el servicio
    // al destruir AuthController borraría al usuario recién autenticado.
    Get.put<AuthService>(
      AuthService(Get.find<AuthRepository>()),
      permanent: true,
    );
    Get.lazyPut<ImageLocalStorage>(ImageLocalStorage.new, fenix: true);
    Get.lazyPut<ImageService>(
      () => ImageService(
        Get.find<ImageLocalStorage>(),
        imagePicker: ImagePicker(),
      ),
      fenix: true,
    );
    Get.lazyPut<GeminiBackendService>(
      () => GeminiBackendService(
        dio: Dio(),
        baseUrl: AppConfig.geminiBackendBaseUrl,
      ),
      fenix: true,
    );
  }
}
