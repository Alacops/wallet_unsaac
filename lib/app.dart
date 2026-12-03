import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/core/router/app_router.dart';
import 'package:wallet_unsaac/core/theme/app_theme.dart';
import 'package:wallet_unsaac/core/theme/theme_cubit.dart';
import 'package:wallet_unsaac/core/theme/theme_preferences.dart';
import 'package:wallet_unsaac/core/theme/theme_state.dart';
import 'package:wallet_unsaac/features/auth/data/repositories/firebase_auth_repository.dart';
import 'package:wallet_unsaac/features/auth/data/repositories/in_memory_auth_repository.dart';
import 'package:wallet_unsaac/features/auth/domain/failures/auth_failure.dart';
import 'package:wallet_unsaac/features/auth/domain/repositories/auth_repository.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_bloc.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_event.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_state.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/firestore_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/cubits/privacy_cubit.dart';

/// Raíz de la aplicación.
///
/// Inyecta las dependencias, crea los blocs y monta `MaterialApp.router` con el
/// enrutador declarativo de la Sesión 4. Decide qué implementación de
/// autenticación usar: Firebase si está listo; el repositorio en memoria si la
/// app corre en modo local. Los parámetros opcionales permiten sustituir los
/// repositorios en las pruebas de widget.
class WalletApp extends StatelessWidget {
  const WalletApp({
    super.key,
    required this.firebaseStatus,
    required this.themePreferences,
    this.walletRepository,
    this.authRepository,
  });

  final FirebaseStatus firebaseStatus;
  final ThemePreferences themePreferences;
  final WalletRepository? walletRepository;
  final AuthRepository? authRepository;

  /// Reto 3 (demo): con `--dart-define=SIMULAR_EXPIRACION=true` la app corre en
  /// modo local y la sesión vence a los 12 s de entrar, para reproducir una
  /// expiración que Firebase no permite forzar en el emulador.
  static const bool _simulateExpiration = bool.fromEnvironment(
    'SIMULAR_EXPIRACION',
  );

  AuthRepository _defaultAuthRepository() {
    if (_simulateExpiration) {
      return InMemoryAuthRepository(expireAfter: const Duration(seconds: 12));
    }
    return firebaseStatus.isReady
        ? FirebaseAuthRepository()
        : InMemoryAuthRepository();
  }

  /// Sesión 5: si Firebase está listo, los movimientos viven en Cloud Firestore;
  /// si no, la app conserva el modo local con datos en memoria. La presentación
  /// no cambia: ambos repositorios cumplen el contrato [WalletRepository].
  WalletRepository _defaultWalletRepository() {
    // Reto 3 (demo): en modo de expiración simulada no hay Firebase, así que el
    // historial también corre en memoria.
    if (_simulateExpiration) return InMemoryWalletRepository();
    return firebaseStatus.isReady
        ? FirestoreWalletRepository()
        : InMemoryWalletRepository();
  }

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<WalletRepository>(
          create: (_) => walletRepository ?? _defaultWalletRepository(),
        ),
        RepositoryProvider<AuthRepository>(
          create: (_) => authRepository ?? _defaultAuthRepository(),
        ),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider<AuthBloc>(
            lazy: false,
            create: (context) =>
                AuthBloc(repository: context.read<AuthRepository>())
                  ..add(const AuthStarted()),
          ),
          BlocProvider<ThemeCubit>(create: (_) => ThemeCubit(themePreferences)),
          BlocProvider<PrivacyCubit>(create: (_) => PrivacyCubit()),
          BlocProvider<MovementsBloc>(
            lazy: false,
            create: (context) =>
                MovementsBloc(repository: context.read<WalletRepository>())
                  ..add(const MovementsStarted()),
          ),
        ],
        child: _WalletView(firebaseStatus: firebaseStatus),
      ),
    );
  }
}

/// Vista con el enrutador. El enrutador se crea en un [State], no en `build`,
/// para no perder la pila de navegación cuando cambia el tema. La escucha de
/// mensajes de autenticación se mantiene para mostrar el `SnackBar` de error o
/// expiración, que antes vivía en el `AuthGate`.
class _WalletView extends StatefulWidget {
  const _WalletView({required this.firebaseStatus});

  final FirebaseStatus firebaseStatus;

  @override
  State<_WalletView> createState() => _WalletViewState();
}

class _WalletViewState extends State<_WalletView> {
  final GlobalKey<ScaffoldMessengerState> _messengerKey =
      GlobalKey<ScaffoldMessengerState>();
  late final AppRouter _router;

  @override
  void initState() {
    super.initState();
    _router = AppRouter(
      authBloc: context.read<AuthBloc>(),
      firebaseStatus: widget.firebaseStatus,
    );
  }

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  static String? _messageOf(AuthState state) => switch (state) {
    AuthAuthenticated(:final message) => message,
    AuthUnauthenticated(:final message) => message,
    _ => null,
  };

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ThemeCubit, ThemeState>(
      builder: (context, themeState) {
        return MaterialApp.router(
          title: 'Wallet UNSAAC',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(themeState.seedColor),
          darkTheme: AppTheme.dark(themeState.seedColor),
          themeMode: themeState.mode,
          scaffoldMessengerKey: _messengerKey,
          routerConfig: _router.router,
          builder: (context, child) {
            return BlocListener<AuthBloc, AuthState>(
              listenWhen: (previous, current) {
                final message = _messageOf(current);
                return message != null && message != _messageOf(previous);
              },
              listener: (context, state) {
                final message = _messageOf(state);
                if (message == null) return;
                // Reto 3: la expiración ofrece volver a iniciar sesión.
                final isExpired = message == AuthMessages.sessionExpired;
                _messengerKey.currentState
                  ?..hideCurrentSnackBar()
                  ..showSnackBar(
                    SnackBar(
                      content: Text(message),
                      action: isExpired
                          ? SnackBarAction(
                              label: 'Volver a iniciar sesión',
                              onPressed: () {},
                            )
                          : null,
                    ),
                  );
              },
              child: child ?? const SizedBox.shrink(),
            );
          },
        );
      },
    );
  }
}
