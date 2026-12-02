class BootstrapAdminCredentials {
  BootstrapAdminCredentials({required this.email, required this.password}) {
    if (email.trim().isEmpty) {
      throw ArgumentError.value(email, 'email', 'No puede estar vacío.');
    }
    if (password.isEmpty) {
      throw ArgumentError.value(password, 'password', 'No puede estar vacía.');
    }
  }

  final String email;
  final String password;
}
