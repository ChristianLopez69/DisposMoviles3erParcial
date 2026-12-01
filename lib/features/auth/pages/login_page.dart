import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../routes/app_routes.dart';
import '../controllers/auth_controller.dart';
import 'auth_form_frame.dart';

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
      title: 'Iniciar sesión',
      description: 'Ingresa con tu correo institucional para reportar o revisar incidencias en el campus.',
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
                    ? 'Ingresa tu contraseña.'
                    : null,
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
                    : const Text('Entrar'),
              );
            }),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                const Flexible(
                  child: Text(
                    '¿No tienes cuenta?',
                    style: AppTextStyles.bodySecondary,
                  ),
                ),
                TextButton(
                  onPressed: () => Get.toNamed(AppRoutes.register),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.titleBlue,
                  ),
                  child: const Text(
                    'Regístrate',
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
    _authController.login(
      identifier: _identifierController.text.trim(),
      password: _passwordController.text,
    );
  }
}
