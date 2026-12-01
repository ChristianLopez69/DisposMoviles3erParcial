import 'package:get/get.dart';

import '../../../services/auth_service.dart';
import '../controllers/auth_controller.dart';

/// Inyecta el controlador de autenticación solo cuando una ruta lo necesita.
class AuthBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<AuthController>(
      () => AuthController(Get.find<AuthService>()),
      fenix: true,
    );
  }
}
