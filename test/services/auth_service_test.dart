import 'package:flutter_test/flutter_test.dart';
import 'package:proyectofinaxd/core/constants/app_roles.dart';
import 'package:proyectofinaxd/data/database/app_database.dart';
import 'package:proyectofinaxd/data/repositories/auth_repository.dart';
import 'package:proyectofinaxd/models/user_model.dart';
import 'package:proyectofinaxd/services/auth_service.dart';

void main() {
  group('AuthService', () {
    late _MemoryAuthRepository repository;
    late AuthService service;

    setUp(() {
      repository = _MemoryAuthRepository();
      service = AuthService(repository);
    });

    test('registra siempre STUDENT y autentica usando hash y sal', () async {
      final created = await service.register(
        email: 'identificador libre',
        password: 'clave-de-prueba',
      );

      expect(created.role, AppRoles.student);
      expect(created.email, 'identificador libre');
      expect(created.passwordHash, isNot('clave-de-prueba'));
      expect(created.salt, isNotEmpty);
      expect(service.currentUser.value?.id, created.id);

      service.logout();
      expect(service.currentUser.value, isNull);

      final authenticated = await service.login(
        identifier: 'identificador libre',
        password: 'clave-de-prueba',
      );
      expect(authenticated.id, created.id);
      expect(service.currentUser.value?.role, AppRoles.student);

      await expectLater(
        service.login(
          identifier: 'identificador libre',
          password: 'clave-incorrecta',
        ),
        throwsA(isA<AuthException>()),
      );
    });

    test(
      'no valida formato de correo y rechaza identificador duplicado',
      () async {
        await service.register(email: 'texto-libre', password: 'clave');

        await expectLater(
          service.register(email: 'texto-libre', password: 'otra-clave'),
          throwsA(isA<AuthException>()),
        );
      },
    );
  });
}

class _MemoryAuthRepository extends AuthRepository {
  _MemoryAuthRepository() : super(AppDatabase(databasePath: 'unused.db'));

  final Map<String, UserModel> _usersById = <String, UserModel>{};

  @override
  Future<void> registerUser(UserModel user) async {
    if (_usersById.values.any((existing) => existing.email == user.email)) {
      throw const AuthRepositoryException('Identificador duplicado.');
    }
    _usersById[user.id] = user;
  }

  @override
  Future<UserModel?> findByIdentifier(String identifier) async {
    for (final user in _usersById.values) {
      if (user.id == identifier || user.email == identifier) return user;
    }
    return null;
  }
}
