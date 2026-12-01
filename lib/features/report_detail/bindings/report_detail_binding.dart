import 'package:get/get.dart';

import '../../../data/repositories/report_repository.dart';
import '../../../services/auth_service.dart';
import '../../../services/image_service.dart';
import '../controllers/report_detail_controller.dart';

/// Inyecta dependencias para leer, actualizar y eliminar un reporte concreto.
class ReportDetailBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<ReportDetailController>(
      () => ReportDetailController(
        Get.find<AuthService>(),
        Get.find<ImageService>(),
        Get.find<ReportRepository>(),
      ),
    );
  }
}
