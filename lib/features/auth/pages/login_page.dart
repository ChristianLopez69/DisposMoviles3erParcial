import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../routes/app_routes.dart';
import '../controllers/auth_controller.dart';
import 'auth_form_frame.dart';

/// Formulario de ingreso por correo o identificador local.
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _identifierController = TextEditingController();
  final _passwordController = TextEditingController();
  final AuthController _authController = Get.find<AuthController>();

  @override
  void dispose() {
    _identifierController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AuthFormFrame(
      eyebrow: '01 / ACCESO LOCAL',
      title: 'Bienvenido',
      description: 'Inicia sesión para consultar y reportar problemas dentro del campus.',
      form: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            TextFormField(
              controller: _identifierController,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const <String>[AutofillHints.username],
              decoration: const InputDecoration(
                labelText: 'Correo o identificador',
                prefixIcon: Icon(Icons.alternate_email_rounded),
              ),
              // Solo se comprueba que exista un valor; no hay regla de formato
              // ni dominio de correo.
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Escribe tu correo o identificador.'
                  : null,
            ),
            const SizedBox(height: 16),
            Obx(() {
              final visible = _authController.isPasswordVisible.value;
              return TextFormField(
                controller: _passwordController,
                obscureText: !visible,
                textInputAction: TextInputAction.done,
                autofillHints: const <String>[AutofillHints.password],
                onFieldSubmitted: (_) => _submit(),
                decoration: InputDecoration(
                  labelText: 'Contraseña',
                  prefixIcon: const Icon(Icons.lock_outline_rounded),
                  suffixIcon: IconButton(
                    tooltip: visible
                        ? 'Ocultar contraseña'
                        : 'Mostrar contraseña',
                    onPressed: _authController.togglePasswordVisibility,
                    icon: Icon(
                      visible
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                    ),
                  ),
                ),
                validator: (value) => value == null || value.isEmpty
                    ? 'Escribe tu contraseña.'
                    : null,
              );
            }),
            const SizedBox(height: 10),
            const Text(
              'ADMIN: disponible solo si se aprovisionó al iniciar la app.',
              style: AppTextStyles.metadata,
            ),
            if (kDebugMode) ...<Widget>[
              const SizedBox(height: 6),
              const Text(
                'Para pruebas locales, usa BOOTSTRAP_ADMIN_EMAIL y '
                'BOOTSTRAP_ADMIN_PASSWORD mediante --dart-define.',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                  height: 1.4,
                ),
              ),
            ],
            const SizedBox(height: 24),
            Obx(() {
              final loading = _authController.isLoading.value;
              return ElevatedButton(
                onPressed: loading ? null : _submit,
                child: loading
                    ? const SizedBox(
                        width: 21,
                        height: 21,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.4,
                          color: AppColors.onAccent,
                        ),
                      )
                    : const Text('INICIAR SESIÓN'),
              );
            }),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                const Flexible(
                  child: Text(
                    '¿Aún no tienes cuenta?',
                    style: AppTextStyles.bodySecondary,
                  ),
                ),
                TextButton(
                  onPressed: () => Get.toNamed(AppRoutes.register),
                  child: const Text('Crear cuenta'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Evita enviar el formulario si hay campos vacíos y delega la autenticación.
  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    _authController.login(
      identifier: _identifierController.text.trim(),
      password: _passwordController.text,
    );
  }
}
