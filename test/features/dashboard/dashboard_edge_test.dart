import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/dashboard/domain/entities/dashboard_data.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';

/// Sesión 9 · Casos límite del cálculo del panel.
///
/// El cálculo vive en el dominio, así que sus bordes se prueban sin levantar la
/// interfaz: un filtro que no coincide con nada y un período con más egresos que
/// ingresos (saldo negativo).
Movement _movement(
  String id,
  double amount,
  MovementType type,
  DateTime date,
  String category,
) {
  return Movement(
    id: id,
    title: 'Movimiento $id',
    category: category,
    amount: amount,
    type: type,
    date: date,
  );
}

void main() {
  test('un filtro sin coincidencias devuelve un panel vacío', () {
    final summary = WalletSummary(
      movements: [
        _movement(
          '1',
          1200,
          MovementType.income,
          DateTime(2026, 11, 2),
          'Trabajo',
        ),
        _movement('2', 450, MovementType.income, DateTime(2026, 11, 3), 'Beca'),
      ],
    );

    final data = DashboardCalculator.build(summary, type: MovementType.expense);

    expect(data.isEmpty, isTrue);
    expect(data.balance, 0);
    expect(data.byMonth, isEmpty);
    expect(data.byCategory, isEmpty);
  });

  test('un período con más egresos que ingresos da saldo negativo', () {
    final summary = WalletSummary(
      movements: [
        _movement('1', 300, MovementType.income, DateTime(2026, 12, 1), 'Beca'),
        _movement(
          '2',
          500,
          MovementType.expense,
          DateTime(2026, 12, 2),
          'Alquiler',
        ),
        _movement(
          '3',
          120,
          MovementType.expense,
          DateTime(2026, 12, 3),
          'Comida',
        ),
      ],
    );

    final data = DashboardCalculator.build(summary);

    expect(data.income, 300);
    expect(data.expenses, 620);
    expect(data.balance, -320);
    expect(data.balanceSeries.last.balance, -320);
  });
}
