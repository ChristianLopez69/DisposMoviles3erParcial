import 'package:get/get.dart';

import '../../../data/repositories/report_repository.dart';
import '../../../services/auth_service.dart';
import '../controllers/home_controller.dart';

/// Construye el controlador del tablero con servicios compartidos del binding global.
class HomeBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<HomeController>(
      () =>
          HomeController(Get.find<AuthService>(), Get.find<ReportRepository>()),
    );
  }
}
