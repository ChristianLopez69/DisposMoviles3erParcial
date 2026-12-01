import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../routes/app_routes.dart';
import '../controllers/auth_controller.dart';
import 'auth_form_frame.dart';

/// Formulario público de alta; el rol no se puede escoger ni modificar.
class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmationController = TextEditingController();
  final AuthController _authController = Get.find<AuthController>();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _confirmationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AuthFormFrame(
      eyebrow: '02 / NUEVA CUENTA',
      title: 'Únete al campus',
      description: 'Crea una cuenta para informar sobre problemas y dar seguimiento a tus reportes.',
      form: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            TextFormField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const <String>[AutofillHints.username],
              decoration: const InputDecoration(
                labelText: 'Correo o identificador',
                prefixIcon: Icon(Icons.alternate_email_rounded),
              ),
              // El identificador se trata como texto libre: no se comprueba
              // sintaxis ni dominio de correo.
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
                textInputAction: TextInputAction.next,
                autofillHints: const <String>[AutofillHints.newPassword],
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
                    ? 'Escribe una contraseña.'
                    : null,
              );
            }),
            const SizedBox(height: 16),
            Obx(() {
              final visible = _authController.isConfirmationVisible.value;
              return TextFormField(
                controller: _confirmationController,
                obscureText: !visible,
                textInputAction: TextInputAction.done,
                autofillHints: const <String>[AutofillHints.newPassword],
                onFieldSubmitted: (_) => _submit(),
                decoration: InputDecoration(
                  labelText: 'Confirma tu contraseña',
                  prefixIcon: const Icon(Icons.verified_user_outlined),
                  suffixIcon: IconButton(
                    tooltip: visible
                        ? 'Ocultar contraseña'
                        : 'Mostrar contraseña',
                    onPressed: _authController.toggleConfirmationVisibility,
                    icon: Icon(
                      visible
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                    ),
                  ),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Confirma tu contraseña.';
                  }
                  if (value != _passwordController.text) {
                    return 'Las contraseñas no coinciden.';
                  }
                  return null;
                },
              );
            }),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.elevatedSurface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.outline),
              ),
              child: const Row(
                children: <Widget>[
                  Icon(
                    Icons.shield_outlined,
                    color: AppColors.secondary,
                    size: 19,
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'El registro crea una cuenta STUDENT. Las cuentas ADMIN '
                      'se aprovisionan por separado.',
                      style: AppTextStyles.bodySecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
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
                    : const Text('CREAR CUENTA'),
              );
            }),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                const Flexible(
                  child: Text(
                    '¿Ya tienes una cuenta?',
                    style: AppTextStyles.bodySecondary,
                  ),
                ),
                TextButton(
                  onPressed: () => Get.offNamed(AppRoutes.login),
                  child: const Text('Iniciar sesión'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Valida campos requeridos y deja que AuthService asigne siempre STUDENT.
  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    _authController.register(
      email: _emailController.text.trim(),
      password: _passwordController.text,
    );
  }
}
