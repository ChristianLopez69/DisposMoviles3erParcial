import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/constants/app_roles.dart';
import '../../../models/user_model.dart';
import '../../../routes/app_routes.dart';
import '../../../services/auth_service.dart';

/// Expone el estado de autenticación y coordina las acciones de la UI.
class AuthController extends GetxController {
  AuthController(this._authService);

  final AuthService _authService;

  /// Evita múltiples envíos mientras una operación de autenticación está activa.
  final RxBool isLoading = false.obs;

  /// Controla si el campo de contraseña se presenta en texto visible.
  final RxBool isPasswordVisible = false.obs;

  /// Controla por separado la confirmación de contraseña en el registro.
  final RxBool isConfirmationVisible = false.obs;

  /// Copia reactiva de la sesión para que las vistas reaccionen al login/logout.
  final Rxn<UserModel> currentUser = Rxn<UserModel>();

  Worker? _sessionWorker;

  @override
  void onInit() {
    super.onInit();
    currentUser.value = _authService.currentUser.value;
    _sessionWorker = ever<UserModel?>(
      _authService.currentUser,
      (user) => currentUser.value = user,
    );
  }

  /// Verifica credenciales y redirige al destino correspondiente al rol.
  Future<void> login({
    required String identifier,
    required String password,
  }) async {
    if (isLoading.value) return;
    isLoading.value = true;
    try {
      final user = await _authService.login(
        identifier: identifier,
        password: password,
      );
      Get.offAllNamed(_destinationFor(user.role));
    } on AuthException catch (error) {
      _showError(error.message);
    } finally {
      isLoading.value = false;
    }
  }

  /// Registra siempre un STUDENT y deja la sesión iniciada al completarse.
  Future<void> register({
    required String email,
    required String password,
  }) async {
    if (isLoading.value) return;
    isLoading.value = true;
    try {
      final user = await _authService.register(
        email: email,
        password: password,
      );
      Get.offAllNamed(_destinationFor(user.role));
    } on AuthException catch (error) {
      _showError(error.message);
    } finally {
      isLoading.value = false;
    }
  }

  /// Invalida la sesión reactiva y vuelve a la pantalla de login.
  void logout() {
    _authService.logout();
    Get.offAllNamed(AppRoutes.login);
  }

  /// Alterna la visibilidad de la contraseña principal.
  void togglePasswordVisibility() {
    isPasswordVisible.toggle();
  }

  /// Alterna la visibilidad de la confirmación del registro.
  void toggleConfirmationVisibility() {
    isConfirmationVisible.toggle();
  }

  String _destinationFor(String role) =>
      role == AppRoles.admin ? AppRoutes.adminHome : AppRoutes.home;

  void _showError(String message) {
    Get.snackbar(
      'No se pudo continuar',
      message,
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: const Color(0xFF3A1D2A),
      colorText: const Color(0xFFF2F7FC),
      borderColor: const Color(0xFFFF6B6B),
      borderWidth: 1,
      margin: const EdgeInsets.all(16),
    );
  }

  @override
  void onClose() {
    _sessionWorker?.dispose();
    super.onClose();
  }
}
