import 'package:flutter_test/flutter_test.dart';
import 'package:proyectofinaxd/core/utils/password_hasher.dart';

void main() {
  group('PasswordHasher', () {
    test('crea sales distintas y verifica solo la contraseña correcta', () {
      final firstSalt = PasswordHasher.generateSalt();
      final secondSalt = PasswordHasher.generateSalt();
      final passwordHash = PasswordHasher.hashPassword(
        'campus-secret',
        firstSalt,
      );

      expect(firstSalt, hasLength(64));
      expect(secondSalt, isNot(firstSalt));
      expect(
        PasswordHasher.verifyPassword(
          password: 'campus-secret',
          salt: firstSalt,
          passwordHash: passwordHash,
        ),
        isTrue,
      );
      expect(
        PasswordHasher.verifyPassword(
          password: 'otra-clave',
          salt: firstSalt,
          passwordHash: passwordHash,
        ),
        isFalse,
      );
    });

    test('rechaza una longitud de sal no positiva', () {
      expect(
        () => PasswordHasher.generateSalt(lengthBytes: 0),
        throwsArgumentError,
      );
    });
  });
}
