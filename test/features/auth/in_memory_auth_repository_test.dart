import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/core/config/demo_credentials.dart';
import 'package:wallet_unsaac/features/auth/data/repositories/in_memory_auth_repository.dart';
import 'package:wallet_unsaac/features/auth/domain/entities/auth_user.dart';

void main() {
  group('InMemoryAuthRepository · expiración demo (Reto 3)', () {
    test(
      'la sesión vence tras expireAfter y emite null sin cierre voluntario',
      () async {
        final repository = InMemoryAuthRepository(
          latency: Duration.zero,
          expireAfter: const Duration(milliseconds: 50),
        );
        await repository.signIn(
          email: DemoCredentials.email,
          password: DemoCredentials.password,
        );

        // Se observa ya con la sesión abierta; el primer valor es el usuario y
        // luego debe llegar el null del vencimiento programado.
        final emitted = <AuthUser?>[];
        final subscription = repository.authStateChanges().listen(emitted.add);
        await Future<void>.delayed(const Duration(milliseconds: 120));
        await subscription.cancel();

        expect(
          emitted.first?.email,
          DemoCredentials.email,
          reason: 'arranca con la sesión activa',
        );
        expect(emitted.last, isNull, reason: 'la sesión expira sola');
      },
    );

    test('signOut cancela el vencimiento programado', () async {
      final repository = InMemoryAuthRepository(
        latency: Duration.zero,
        expireAfter: const Duration(milliseconds: 50),
      );
      await repository.signIn(
        email: DemoCredentials.email,
        password: DemoCredentials.password,
      );
      await repository.signOut();

      final emitted = <AuthUser?>[];
      final subscription = repository.authStateChanges().listen(emitted.add);
      await Future<void>.delayed(const Duration(milliseconds: 120));
      await subscription.cancel();

      // Tras el cierre voluntario no debe llegar una expiración adicional.
      expect(emitted.every((user) => user == null), isTrue);
    });
  });
}
