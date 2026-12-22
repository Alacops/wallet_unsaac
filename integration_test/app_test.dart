import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:wallet_unsaac/app.dart';
import 'package:wallet_unsaac/core/config/firebase_status.dart';
import 'package:wallet_unsaac/core/theme/theme_preferences.dart';

/// Sesión 9 · Prueba de integración del flujo crítico.
///
/// Recorre la app real en un dispositivo o emulador: abre la app, inicia sesión
/// con la cuenta de demostración (modo local, sin Firebase), ve la billetera y
/// abre la pestaña Panel para comprobar las dos gráficas. `integration_test` usa
/// la app completa; por eso se reserva para el camino principal.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('flujo de acceso, billetera y panel', (tester) async {
    // Modo local: Firebase no configurado, así que la app usa el repositorio en
    // memoria con la cuenta de demostración.
    final themePreferences = await ThemePreferences.create();
    await tester.pumpWidget(
      WalletApp(
        firebaseStatus: const FirebaseStatus.notConfigured(),
        themePreferences: themePreferences,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Inicia sesión'), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('login_email')),
      'estudiante@unsaac.edu.pe',
    );
    await tester.enterText(
      find.byKey(const Key('login_password')),
      'wallet123',
    );
    await tester.tap(find.byKey(const Key('login_submit')));
    await tester.pumpAndSettle();

    expect(find.text('Saldo disponible'), findsOneWidget);

    await tester.tap(find.text('Panel').last);
    await tester.pumpAndSettle();

    expect(find.text('Distribución por categoría'), findsOneWidget);

    // El gráfico de barras queda más abajo en el panel: el ListView lo construye
    // de forma perezosa, así que hay que desplazarse hasta que sea visible.
    await tester.scrollUntilVisible(
      find.text('Ingresos y egresos por mes'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Ingresos y egresos por mes'), findsOneWidget);
  });
}
