import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

/// Genera sales individuales y hashes SHA-256 para contraseñas locales.
///
/// La sal se guarda junto al hash, nunca la contraseña original. SHA-256 se
/// utiliza aquí porque así lo requiere esta fase; para una aplicación expuesta
/// a ataques de diccionario conviene migrar a una función deliberadamente lenta
/// de derivación de claves cuando se defina ese requisito.
class PasswordHasher {
  PasswordHasher._();

  /// Crea una sal hexadecimal aleatoria usando el generador criptográfico.
  static String generateSalt({int lengthBytes = 32, Random? random}) {
    if (lengthBytes <= 0) {
      throw ArgumentError.value(
        lengthBytes,
        'lengthBytes',
        'Debe ser mayor que cero.',
      );
    }

    final secureRandom = random ?? Random.secure();
    return List<String>.generate(
      lengthBytes,
      (_) => secureRandom.nextInt(256).toRadixString(16).padLeft(2, '0'),
      growable: false,
    ).join();
  }

  /// Calcula el SHA-256 hexadecimal de la contraseña junto con su sal.
  static String hashPassword(String password, String salt) {
    final bytes = utf8.encode('$salt:$password');
    return sha256.convert(bytes).toString();
  }

  /// Verifica la contraseña sin salir anticipadamente al comparar el hash.
  static bool verifyPassword({
    required String password,
    required String salt,
    required String passwordHash,
  }) {
    final expected = utf8.encode(passwordHash);
    final actual = utf8.encode(hashPassword(password, salt));
    final comparisonLength = expected.length > actual.length
        ? expected.length
        : actual.length;
    var difference = expected.length ^ actual.length;

    for (var index = 0; index < comparisonLength; index++) {
      final expectedByte = index < expected.length ? expected[index] : 0;
      final actualByte = index < actual.length ? actual[index] : 0;
      difference |= expectedByte ^ actualByte;
    }

    return difference == 0;
  }
}
