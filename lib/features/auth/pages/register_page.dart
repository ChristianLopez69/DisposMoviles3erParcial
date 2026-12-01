import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../routes/app_routes.dart';
import '../controllers/auth_controller.dart';
import 'auth_form_frame.dart';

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
      title: 'Crear cuenta',
      description: 'Regístrate con tu correo institucional para reportar incidencias y darles seguimiento.',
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
                labelText: 'Correo institucional',
                hintText: 'nombre.apellido@ucb.edu.bo',
                prefixIcon: Icon(Icons.alternate_email_rounded),
              ),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Ingresa tu correo institucional.'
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
                    ? 'Ingresa una contraseña.'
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
                  labelText: 'Confirmar contraseña',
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
                          strokeWidth: 2.2,
                          color: AppColors.onAccent,
                        ),
                      )
                    : const Text('Crear cuenta'),
              );
            }),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                const Flexible(
                  child: Text(
                    '¿Ya tienes cuenta?',
                    style: AppTextStyles.bodySecondary,
                  ),
                ),
                TextButton(
                  onPressed: () => Get.offNamed(AppRoutes.login),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.titleBlue,
                  ),
                  child: const Text(
                    'Inicia sesión',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    _authController.register(
      email: _emailController.text.trim(),
      password: _passwordController.text,
    );
  }
}
