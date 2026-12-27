import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wallet_unsaac/core/config/app_flavor.dart';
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
import 'package:wallet_unsaac/features/weather/data/cache/weather_cache.dart';
import 'package:wallet_unsaac/features/weather/data/repositories/open_meteo_weather_repository.dart';
import 'package:wallet_unsaac/features/weather/domain/repositories/weather_repository.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather/weather_bloc.dart';
import 'package:wallet_unsaac/features/exchange/data/repositories/er_api_exchange_repository.dart';
import 'package:wallet_unsaac/features/exchange/domain/repositories/exchange_repository.dart';
import 'package:wallet_unsaac/features/exchange/presentation/blocs/exchange/exchange_bloc.dart';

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
    this.weatherRepository,
    this.exchangeRepository,
  });

  final FirebaseStatus firebaseStatus;
  final ThemePreferences themePreferences;
  final WalletRepository? walletRepository;
  final AuthRepository? authRepository;

  /// Sesión 7: repositorio del clima externo. Es inyectable para que las
  /// pruebas usen un doble; en producción toma Open-Meteo por defecto.
  final WeatherRepository? weatherRepository;

  /// Reto 1: repositorio del tipo de cambio (segunda fuente REST), inyectable.
  final ExchangeRepository? exchangeRepository;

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
        RepositoryProvider<WeatherRepository>(
          create: (_) => weatherRepository ?? OpenMeteoWeatherRepository(),
        ),
        RepositoryProvider<ExchangeRepository>(
          create: (_) => exchangeRepository ?? ErApiExchangeRepository(),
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
          // Sesión 7: la consulta del clima no arranca sola; espera al botón.
          // Lleva una caché para mostrar el último dato si la red falla (Reto 2).
          BlocProvider<WeatherBloc>(
            create: (context) => WeatherBloc(
              repository: context.read<WeatherRepository>(),
              cache: const SharedPreferencesWeatherCache(),
            ),
          ),
          // Reto 1: segunda fuente REST (tipo de cambio), también bajo demanda.
          BlocProvider<ExchangeBloc>(
            create: (context) =>
                ExchangeBloc(repository: context.read<ExchangeRepository>()),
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
        final flavor = AppFlavor.current;
        return MaterialApp.router(
          title: 'Wallet UNSAAC${flavor.labelSuffix}',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(themeState.seedColor),
          darkTheme: AppTheme.dark(themeState.seedColor),
          themeMode: themeState.mode,
          scaffoldMessengerKey: _messengerKey,
          routerConfig: _router.router,
          builder: (context, child) {
            // Reto 3: en el entorno dev una cinta "DEV" evita confundir la app de
            // desarrollo con la de producción durante las pruebas.
            final content = flavor.isDev
                ? Banner(
                    location: BannerLocation.topEnd,
                    message: 'DEV',
                    color: Colors.deepOrange,
                    child: child ?? const SizedBox.shrink(),
                  )
                : child ?? const SizedBox.shrink();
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
              child: content,
            );
          },
        );
      },
    );
  }
}
