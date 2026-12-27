import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/core/theme/theme_cubit.dart';
import 'package:wallet_unsaac/core/theme/theme_preferences.dart';
import 'package:wallet_unsaac/features/auth/data/repositories/in_memory_auth_repository.dart';
import 'package:wallet_unsaac/features/auth/presentation/blocs/auth/auth_bloc.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/cubits/privacy_cubit.dart';
import 'package:wallet_unsaac/features/wallet/presentation/pages/wallet_home_page.dart';

/// Monta la pantalla principal con un historial vacío por defecto, para probar
/// el estado vacío y el alta desde el formulario (Sesión 6, Paso 14).
Future<void> _pumpHome(
  WidgetTester tester, {
  List<Movement> movements = const <Movement>[],
}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final prefs = await ThemePreferences.create();
  final repo = InMemoryWalletRepository(
    latency: Duration.zero,
    movements: movements,
  );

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
      ],
      child: const MaterialApp(
        home: WalletHomePage(firebaseStatus: FirebaseStatus.notConfigured()),
      ),
    ),
  );
  await tester.pump(); // procesa la primera emisión del stream reactivo
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('el estado vacío se muestra con una acción para crear', (
    tester,
  ) async {
    await _pumpHome(tester);

    // Desde la Sesión 10 la tarjeta de salud financiera desplaza el estado vacío
    // bajo el viewport; lo traemos a la vista antes de comprobarlo.
    await tester.scrollUntilVisible(
      find.byKey(const Key('empty_movements')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.byKey(const Key('empty_movements')), findsOneWidget);
    expect(find.text('Todavía no registraste movimientos.'), findsOneWidget);
    expect(find.byKey(const Key('add_movement')), findsOneWidget);
  });

  testWidgets('el formulario crea una transacción y actualiza la lista', (
    tester,
  ) async {
    await _pumpHome(tester);

    await tester.tap(find.byKey(const Key('add_movement')));
    await tester.pumpAndSettle();
    expect(find.text('Nueva transacción'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('movement_title')), 'Almuerzo');
    await tester.enterText(
      find.byKey(const Key('movement_category')),
      'Alimentación',
    );
    await tester.enterText(find.byKey(const Key('movement_amount')), '12.50');
    await tester.ensureVisible(find.byKey(const Key('movement_save')));
    await tester.tap(find.byKey(const Key('movement_save')));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Almuerzo'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Almuerzo'), findsOneWidget);
    expect(find.byKey(const Key('empty_movements')), findsNothing);
    expect(find.text('1 registros', skipOffstage: false), findsOneWidget);
  });

  testWidgets('el formulario no se cierra si falta el título', (tester) async {
    await _pumpHome(tester);

    await tester.tap(find.byKey(const Key('add_movement')));
    await tester.pumpAndSettle();

    // Solo se completa el monto; el título queda vacío.
    await tester.enterText(find.byKey(const Key('movement_amount')), '20');
    await tester.ensureVisible(find.byKey(const Key('movement_save')));
    await tester.tap(find.byKey(const Key('movement_save')));
    await tester.pumpAndSettle();

    // La hoja sigue abierta y muestra el mensaje de validación.
    expect(find.text('Nueva transacción'), findsOneWidget);
    expect(find.text('Escribe un título.'), findsOneWidget);
    // El historial detrás de la hoja sigue vacío (construido aunque offstage).
    expect(
      find.byKey(const Key('empty_movements'), skipOffstage: false),
      findsOneWidget,
    );
  });
}
