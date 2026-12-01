import 'package:get/get.dart';

import '../../../data/repositories/report_repository.dart';
import '../../../services/auth_service.dart';
import '../../../services/gemini_backend_service.dart';
import '../../../services/image_service.dart';
import '../controllers/create_report_controller.dart';

/// Inyecta los servicios compartidos requeridos para redactar y guardar reportes.
class CreateReportBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<CreateReportController>(
      () => CreateReportController(
        Get.find<AuthService>(),
        Get.find<ImageService>(),
        Get.find<ReportRepository>(),
        Get.find<GeminiBackendService>(),
      ),
    );
  }
}
