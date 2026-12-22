import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wallet_unsaac/features/auth/domain/entities/auth_user.dart';
import 'package:wallet_unsaac/features/auth/domain/failures/auth_failure.dart';
import 'package:wallet_unsaac/features/auth/domain/repositories/auth_repository.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_bloc.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_event.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_state.dart';

/// Sesión 9 · Pruebas del `AuthBloc` con `mocktail`.
///
/// `mocktail` declara respuestas de la dependencia y verifica las llamadas, sin
/// generar código. Así la prueba no depende de Firebase ni de Internet: controla
/// qué devuelve el repositorio y comprueba la secuencia de estados del bloc.
class _MockAuthRepository extends Mock implements AuthRepository {}

const AuthUser _user = AuthUser(
  uid: 'uid-001',
  email: 'estudiante@unsaac.edu.pe',
  displayName: 'Estudiante UNSAAC',
);

void main() {
  late _MockAuthRepository repository;

  setUp(() {
    repository = _MockAuthRepository();
  });

  blocTest<AuthBloc, AuthState>(
    'inicia sesión con el repositorio simulado',
    build: () {
      when(
        () => repository.signIn(
          email: any(named: 'email'),
          password: any(named: 'password'),
        ),
      ).thenAnswer((_) async => _user);
      return AuthBloc(repository: repository);
    },
    act: (bloc) => bloc.add(
      const AuthLoginRequested(
        email: 'estudiante@unsaac.edu.pe',
        password: 'wallet123',
      ),
    ),
    expect: () => [const AuthLoading(), const AuthAuthenticated(_user)],
    verify: (_) {
      verify(
        () => repository.signIn(
          email: 'estudiante@unsaac.edu.pe',
          password: 'wallet123',
        ),
      ).called(1);
    },
  );

  blocTest<AuthBloc, AuthState>(
    'traduce un fallo simulado de credenciales',
    build: () {
      when(
        () => repository.signIn(
          email: any(named: 'email'),
          password: any(named: 'password'),
        ),
      ).thenThrow(
        const AuthException(
          AuthFailureReason.invalidCredentials,
          AuthMessages.invalidCredentials,
        ),
      );
      return AuthBloc(repository: repository);
    },
    act: (bloc) => bloc.add(
      const AuthLoginRequested(
        email: 'estudiante@unsaac.edu.pe',
        password: 'incorrecta',
      ),
    ),
    expect: () => [
      const AuthLoading(),
      const AuthUnauthenticated(message: AuthMessages.invalidCredentials),
    ],
  );

  blocTest<AuthBloc, AuthState>(
    'observa la sesión restaurada desde el stream simulado',
    build: () {
      when(
        () => repository.authStateChanges(),
      ).thenAnswer((_) => Stream<AuthUser?>.value(_user));
      return AuthBloc(repository: repository);
    },
    act: (bloc) => bloc.add(const AuthStarted()),
    expect: () => [const AuthLoading(), const AuthAuthenticated(_user)],
  );

  blocTest<AuthBloc, AuthState>(
    'cierra sesión con el repositorio simulado',
    build: () {
      when(() => repository.signOut()).thenAnswer((_) async {});
      return AuthBloc(repository: repository);
    },
    seed: () => const AuthAuthenticated(_user),
    act: (bloc) => bloc.add(const AuthLogoutRequested()),
    expect: () => [const AuthLoading(), const AuthUnauthenticated()],
    verify: (_) => verify(() => repository.signOut()).called(1),
  );
}
