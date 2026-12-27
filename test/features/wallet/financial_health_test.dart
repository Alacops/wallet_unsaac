import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/financial_health.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';

/// Construye un resumen con un ingreso y un egreso para fijar la tasa de ahorro.
WalletSummary _summary({required double income, required double expense}) {
  final date = DateTime(2026, 11, 10);
  return WalletSummary(
    movements: [
      if (income > 0)
        Movement(
          id: 'in',
          title: 'Ingreso',
          amount: income,
          type: MovementType.income,
          category: 'Trabajo',
          date: date,
        ),
      if (expense > 0)
        Movement(
          id: 'out',
          title: 'Egreso',
          amount: expense,
          type: MovementType.expense,
          category: 'Comida',
          date: date,
        ),
    ],
  );
}

void main() {
  group('FinancialHealth.fromSummary', () {
    test('sin ingresos ni egresos no tiene datos', () {
      final health = FinancialHealth.fromSummary(
        const WalletSummary(movements: []),
      );
      expect(health.tier, FinancialHealthTier.noData);
      expect(health.hasData, isFalse);
      expect(health.ringFraction, 0);
    });

    test('ahorro de 20 % o más es excelente', () {
      // Ingreso 1000, egreso 800 → tasa 0.20.
      final health = FinancialHealth.fromSummary(
        _summary(income: 1000, expense: 800),
      );
      expect(health.tier, FinancialHealthTier.excellent);
      expect(health.percent, 20);
      expect(health.ringFraction, closeTo(0.20, 1e-9));
    });

    test('ahorro entre 10 % y 20 % es bueno', () {
      // Ingreso 1000, egreso 850 → tasa 0.15.
      final health = FinancialHealth.fromSummary(
        _summary(income: 1000, expense: 850),
      );
      expect(health.tier, FinancialHealthTier.good);
      expect(health.percent, 15);
    });

    test('ahorro menor al 10 % es ajustado', () {
      // Ingreso 1000, egreso 950 → tasa 0.05.
      final health = FinancialHealth.fromSummary(
        _summary(income: 1000, expense: 950),
      );
      expect(health.tier, FinancialHealthTier.tight);
      expect(health.percent, 5);
    });

    test('gastar más de lo que ingresa es riesgo con tasa negativa', () {
      // Ingreso 1000, egreso 1200 → tasa -0.20.
      final health = FinancialHealth.fromSummary(
        _summary(income: 1000, expense: 1200),
      );
      expect(health.tier, FinancialHealthTier.risk);
      expect(health.percent, -20);
      // El anillo queda vacío: no se puede pintar una fracción negativa.
      expect(health.ringFraction, 0);
    });

    test('gastar sin ingresos registrados es el peor escenario', () {
      final health = FinancialHealth.fromSummary(
        _summary(income: 0, expense: 300),
      );
      expect(health.tier, FinancialHealthTier.risk);
      expect(health.savingsRate, -1);
    });

    test('cada nivel ofrece un consejo no vacío', () {
      for (final tier in FinancialHealthTier.values) {
        final health = FinancialHealth(savingsRate: 0, tier: tier);
        expect(health.tip, isNotEmpty);
        expect(health.label, isNotEmpty);
      }
    });
  });
}
