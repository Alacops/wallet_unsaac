import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/dashboard/domain/entities/dashboard_data.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';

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
  group('Reto 1 · serie de saldo acumulado', () {
    test('acumula el saldo por día en orden cronológico', () {
      final summary = WalletSummary(
        movements: [
          _movement(
            '1',
            1000,
            MovementType.income,
            DateTime(2026, 11, 1),
            'Trabajo',
          ),
          _movement(
            '2',
            400,
            MovementType.expense,
            DateTime(2026, 11, 2),
            'Comida',
          ),
          _movement(
            '3',
            100,
            MovementType.expense,
            DateTime(2026, 11, 2),
            'Bus',
          ),
          _movement(
            '4',
            250,
            MovementType.income,
            DateTime(2026, 11, 3),
            'Beca',
          ),
        ],
      );

      final series = DashboardCalculator.build(summary).balanceSeries;

      expect(series, hasLength(3));
      expect(series[0].date, DateTime(2026, 11, 1));
      expect(series[0].balance, 1000);
      // Día 2: dos egresos (400 + 100) sobre el saldo previo de 1000.
      expect(series[1].date, DateTime(2026, 11, 2));
      expect(series[1].balance, 500);
      // Día 3: ingreso de 250.
      expect(series[2].balance, 750);
    });

    test('un resumen vacío no produce serie', () {
      final data = DashboardCalculator.build(
        const WalletSummary(movements: []),
      );
      expect(data.balanceSeries, isEmpty);
    });
  });

  group('Reto 2 · comparación con el mes anterior', () {
    test('calcula la variación porcentual de egresos', () {
      final summary = WalletSummary(
        movements: [
          _movement(
            '1',
            200,
            MovementType.expense,
            DateTime(2026, 11, 4),
            'Educación',
          ),
          _movement(
            '2',
            300,
            MovementType.expense,
            DateTime(2026, 12, 1),
            'Educación',
          ),
        ],
      );

      // De 200 a 300 egresos: +50 %.
      expect(DashboardCalculator.build(summary).expenseChangePct, 50);
    });

    test(
      'es nulo cuando el mes anterior no tuvo egresos (división por cero)',
      () {
        final summary = WalletSummary(
          movements: [
            _movement(
              '1',
              500,
              MovementType.income,
              DateTime(2026, 11, 2),
              'Trabajo',
            ),
            _movement(
              '2',
              300,
              MovementType.expense,
              DateTime(2026, 12, 1),
              'Educación',
            ),
          ],
        );

        expect(DashboardCalculator.build(summary).expenseChangePct, isNull);
      },
    );

    test('es nulo cuando solo hay un mes', () {
      final summary = WalletSummary(
        movements: [
          _movement(
            '1',
            300,
            MovementType.expense,
            DateTime(2026, 12, 1),
            'Educación',
          ),
        ],
      );

      expect(DashboardCalculator.build(summary).expenseChangePct, isNull);
    });
  });

  group('Reto 3 · exportación a CSV', () {
    test('genera encabezado y una fila por categoría', () {
      final csv = DashboardCsv.fromCategories(const [
        CategoryTotal(category: 'Trabajo', total: 1200, count: 1),
        CategoryTotal(category: 'Educación', total: 500.5, count: 2),
      ]);

      final lines = csv.trim().split('\n');
      expect(lines.first, 'categoria,total,movimientos');
      expect(lines[1], 'Trabajo,1200.00,1');
      expect(lines[2], 'Educación,500.50,2');
    });

    test('entrecomilla categorías con coma', () {
      final csv = DashboardCsv.fromCategories(const [
        CategoryTotal(category: 'Comida, bebida', total: 40, count: 1),
      ]);

      expect(csv, contains('"Comida, bebida",40.00,1'));
    });
  });
}
