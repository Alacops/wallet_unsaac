import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/presentation/widgets/financial_health_card.dart';

WalletSummary _summary() => WalletSummary(
  movements: [
    Movement(
      id: 'in',
      title: 'Sueldo',
      amount: 1000,
      type: MovementType.income,
      category: 'Trabajo',
      date: DateTime(2026, 11, 10),
    ),
    Movement(
      id: 'out',
      title: 'Comida',
      amount: 800,
      type: MovementType.expense,
      category: 'Comida',
      date: DateTime(2026, 11, 11),
    ),
  ],
);

Future<void> _pump(WidgetTester tester, {required bool hide}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: FinancialHealthCard(summary: _summary(), hideBalance: hide),
      ),
    ),
  );
  // Deja avanzar la animación del anillo.
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('muestra el nivel y el porcentaje cuando el saldo es visible', (
    tester,
  ) async {
    await _pump(tester, hide: false);
    expect(find.text('Salud financiera'), findsOneWidget);
    expect(find.text('Excelente'), findsOneWidget);
    expect(find.text('20%'), findsOneWidget);
  });

  testWidgets('oculta el porcentaje cuando el saldo está oculto', (
    tester,
  ) async {
    await _pump(tester, hide: true);
    expect(find.text('20%'), findsNothing);
    expect(find.text('Oculta'), findsOneWidget);
    expect(find.byIcon(Icons.lock_outline_rounded), findsOneWidget);
  });
}
