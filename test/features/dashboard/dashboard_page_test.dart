import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/dashboard/presentation/pages/dashboard_page.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';

Future<void> _pumpDashboard(WidgetTester tester) async {
  final repository = InMemoryWalletRepository(latency: Duration.zero);
  await tester.pumpWidget(
    MaterialApp(
      home: BlocProvider<MovementsBloc>(
        create: (_) =>
            MovementsBloc(repository: repository)
              ..add(const MovementsStarted()),
        child: const DashboardPage(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('el panel muestra indicadores y las gráficas', (tester) async {
    await _pumpDashboard(tester);

    expect(find.text('Panel'), findsOneWidget);
    expect(find.text('Distribución por categoría'), findsOneWidget);
    expect(find.text('Ingresos y egresos por mes'), findsOneWidget);
    expect(find.text('Ingresos'), findsWidgets);
    expect(find.text('Egresos'), findsWidgets);
    expect(
      find.text('7 movimientos en el período seleccionado'),
      findsOneWidget,
    );
  });

  testWidgets('los filtros de tipo actualizan el panel', (tester) async {
    await _pumpDashboard(tester);

    await tester.tap(find.byKey(const Key('dashboard_filter_expense')));
    await tester.pumpAndSettle();

    expect(
      find.text('4 movimientos en el período seleccionado'),
      findsOneWidget,
    );
  });

  testWidgets('Reto 1: la gráfica de saldo acumulado aparece en el panel', (
    tester,
  ) async {
    await _pumpDashboard(tester);

    await tester.scrollUntilVisible(
      find.text('Saldo acumulado por día'),
      300,
      scrollable: find.byType(Scrollable),
    );

    expect(find.text('Saldo acumulado por día'), findsOneWidget);
  });

  testWidgets('Reto 3: el botón exporta el CSV de categorías al portapapeles', (
    tester,
  ) async {
    final clips = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          clips.add((call.arguments as Map)['text'] as String);
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );

    await _pumpDashboard(tester);
    await tester.scrollUntilVisible(
      find.byKey(const Key('dashboard_export')),
      300,
      scrollable: find.byType(Scrollable),
    );
    await tester.tap(find.byKey(const Key('dashboard_export')));
    await tester.pump();

    expect(clips, hasLength(1));
    expect(clips.first, startsWith('categoria,total,movimientos'));
    expect(
      find.text('CSV de categorías copiado al portapapeles.'),
      findsOneWidget,
    );
  });
}
