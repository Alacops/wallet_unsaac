import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/core/theme/app_theme.dart';
import 'package:wallet_unsaac/core/theme/theme_cubit.dart';
import 'package:wallet_unsaac/core/theme/theme_preferences.dart';
import 'package:wallet_unsaac/core/theme/theme_state.dart';
import 'package:wallet_unsaac/features/auth/data/repositories/in_memory_auth_repository.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_bloc.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/cubits/privacy_cubit.dart';
import 'package:wallet_unsaac/features/wallet/presentation/pages/wallet_home_page.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather/weather_bloc.dart';
import 'package:wallet_unsaac/features/exchange/presentation/blocs/exchange/exchange_bloc.dart';

import '../weather/helpers/fake_weather_repository.dart';
import '../exchange/helpers/fake_exchange_repository.dart';

/// Repositorio que falla, para comprobar la vista de error.
class _FailingRepository implements WalletRepository {
  @override
  Future<WalletSummary> loadSummary() async => throw Exception('sin conexión');

  @override
  Stream<WalletSummary> watchSummary() =>
      Stream<WalletSummary>.error(Exception('sin conexión'));

  @override
  Stream<WalletSummary> watchMonth(DateTime month) =>
      Stream<WalletSummary>.error(Exception('sin conexión'));

  @override
  Future<WalletSummary> addMovement(Movement movement) async =>
      throw Exception('sin conexión');

  @override
  Future<WalletSummary> updateMovement(Movement movement) async =>
      throw Exception('sin conexión');

  @override
  Future<WalletSummary> removeMovement(String movementId) async =>
      throw Exception('sin conexión');

  @override
  Future<WalletSummary> softDelete(String movementId) async =>
      throw Exception('sin conexión');

  @override
  Future<WalletSummary> restore(String movementId) async =>
      throw Exception('sin conexión');

  @override
  Future<List<Movement>> loadTrash() async => throw Exception('sin conexión');

  @override
  Future<WalletSummary> clearMovements() async =>
      throw Exception('sin conexión');
}

/// Repositorio que carga bien pero falla al agregar, para comprobar que el
/// fallo de alta muestra un SnackBar y conserva la lista (Reto 3).
class _AddFailingRepository implements WalletRepository {
  final List<Movement> _movements = <Movement>[
    Movement(
      id: 'tx-001',
      title: 'Sueldo de prácticas',
      category: 'Trabajo',
      amount: 1200,
      type: MovementType.income,
      date: DateTime(2026, 11, 2),
    ),
  ];

  @override
  Future<WalletSummary> loadSummary() async =>
      WalletSummary(movements: List<Movement>.unmodifiable(_movements));

  @override
  Stream<WalletSummary> watchSummary() => Stream<WalletSummary>.value(
    WalletSummary(movements: List<Movement>.unmodifiable(_movements)),
  );

  @override
  Stream<WalletSummary> watchMonth(DateTime month) => watchSummary();

  @override
  Future<WalletSummary> addMovement(Movement movement) async =>
      throw Exception('sin conexión');

  @override
  Future<WalletSummary> updateMovement(Movement movement) async =>
      throw Exception('sin conexión');

  @override
  Future<WalletSummary> removeMovement(String movementId) async =>
      throw Exception('sin conexión');

  @override
  Future<WalletSummary> softDelete(String movementId) async =>
      throw Exception('sin conexión');

  @override
  Future<WalletSummary> restore(String movementId) async =>
      throw Exception('sin conexión');

  @override
  Future<List<Movement>> loadTrash() async =>
      WalletSummary(movements: _movements).movements
          .where((movement) => !movement.isActive)
          .toList();

  @override
  Future<WalletSummary> clearMovements() async =>
      throw Exception('sin conexión');
}

Future<void> _pumpHome(
  WidgetTester tester, {
  WalletRepository? repository,
}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final prefs = await ThemePreferences.create();
  final repo = repository ?? InMemoryWalletRepository(latency: Duration.zero);

  await tester.pumpWidget(
    MultiBlocProvider(
      providers: [
        BlocProvider<ThemeCubit>(create: (_) => ThemeCubit(prefs)),
        BlocProvider<PrivacyCubit>(create: (_) => PrivacyCubit()),
        BlocProvider<AuthBloc>(
          create: (_) => AuthBloc(repository: InMemoryAuthRepository()),
        ),
        BlocProvider<MovementsBloc>(
          create: (_) =>
              MovementsBloc(repository: repo)..add(const MovementsStarted()),
        ),
        // Sesión 7: el panel incluye las tarjetas de clima y tipo de cambio.
        // Sus blocs quedan en estado inicial (no consultan hasta el botón), así
        // que los dobles no tocan la red en estas pruebas.
        BlocProvider<WeatherBloc>(
          create: (_) => WeatherBloc(repository: FakeWeatherRepository()),
        ),
        BlocProvider<ExchangeBloc>(
          create: (_) => ExchangeBloc(repository: FakeExchangeRepository()),
        ),
      ],
      child: BlocBuilder<ThemeCubit, ThemeState>(
        builder: (context, state) => MaterialApp(
          theme: AppTheme.light(state.seedColor),
          darkTheme: AppTheme.dark(state.seedColor),
          themeMode: state.mode,
          home: const WalletHomePage(
            firebaseStatus: FirebaseStatus.notConfigured(),
          ),
        ),
      ),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('estado de éxito muestra el saldo y los movimientos', (
    tester,
  ) async {
    await _pumpHome(tester);
    await tester.pump(); // procesa el microtask de loadSummary → Success

    expect(find.text('S/ 1,274.60'), findsOneWidget);

    // Desde la Sesión 10 la cabecera, el saldo y la tarjeta de salud financiera
    // empujan la lista bajo el viewport; traemos cada elemento a la vista antes
    // de comprobarlo (el ListView construye sus hijos de forma perezosa).
    await tester.scrollUntilVisible(
      find.text('Últimos movimientos'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Últimos movimientos'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Sueldo de prácticas'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Sueldo de prácticas'), findsOneWidget);
  });

  testWidgets('el botón de ojo oculta y muestra el saldo (Reto 2)', (
    tester,
  ) async {
    await _pumpHome(tester);
    await tester.pump();

    expect(find.text('S/ 1,274.60'), findsOneWidget);

    await tester.tap(find.byTooltip('Ocultar saldo'));
    await tester.pump();

    expect(find.text('S/ 1,274.60'), findsNothing);
    expect(find.byTooltip('Mostrar saldo'), findsOneWidget);
  });

  testWidgets('estado de error muestra mensaje y botón Reintentar (Reto 3)', (
    tester,
  ) async {
    await _pumpHome(tester, repository: _FailingRepository());
    await tester.pump();

    expect(find.text(MovementsBloc.loadFailureMessage), findsOneWidget);
    expect(find.text('Reintentar'), findsOneWidget);
  });

  testWidgets('fallo de alta muestra SnackBar y conserva la lista (Reto 3)', (
    tester,
  ) async {
    await _pumpHome(tester, repository: _AddFailingRepository());
    await tester.pump(); // procesa la carga inicial exitosa

    await tester.scrollUntilVisible(
      find.text('Últimos movimientos'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Últimos movimientos'), findsOneWidget);

    // Abre el formulario desde el FAB, lo completa y guarda (Sesión 6).
    await tester.tap(find.byKey(const Key('add_movement')));
    await tester.pumpAndSettle();
    expect(find.text('Nueva transacción'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('movement_title')), 'Prueba');
    await tester.enterText(
      find.byKey(const Key('movement_category')),
      'Varios',
    );
    await tester.enterText(find.byKey(const Key('movement_amount')), '10');
    await tester.ensureVisible(find.byKey(const Key('movement_save')));
    await tester.tap(find.byKey(const Key('movement_save')));
    await tester.pumpAndSettle(); // cierra la hoja y procesa el fallo de alta

    expect(find.text(MovementsBloc.addFailureMessage), findsOneWidget);
    // La lista no se reemplaza por la vista de error de carga.
    expect(find.text('Últimos movimientos'), findsOneWidget);
    expect(find.text(MovementsBloc.loadFailureMessage), findsNothing);
  });
}
