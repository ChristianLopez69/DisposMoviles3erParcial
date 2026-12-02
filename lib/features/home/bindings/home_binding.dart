import 'package:get/get.dart';

import '../../../data/repositories/report_repository.dart';
import '../../../services/auth_service.dart';
import '../controllers/home_controller.dart';

class HomeBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<HomeController>(
      () =>
          HomeController(Get.find<AuthService>(), Get.find<ReportRepository>()),
    );
  }
}
