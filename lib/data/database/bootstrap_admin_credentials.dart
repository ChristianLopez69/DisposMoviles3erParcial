/// Credenciales inyectadas para el primer administrador de una instalación.
///
/// No hay correos ni contraseñas de administración predeterminados en el
/// código. El punto de composición de la aplicación debe proporcionar estas
/// credenciales al inicializar la base local.
class BootstrapAdminCredentials {
  /// Valida únicamente que los valores no estén vacíos, no el formato del email.
  BootstrapAdminCredentials({required this.email, required this.password}) {
    if (email.trim().isEmpty) {
      throw ArgumentError.value(email, 'email', 'No puede estar vacío.');
    }
    if (password.isEmpty) {
      throw ArgumentError.value(password, 'password', 'No puede estar vacía.');
    }
  }

  /// Correo identificador, sin validación de sintaxis o dominio.
  final String email;

  /// Contraseña inicial, transformada inmediatamente en hash y sal.
  final String password;
}
