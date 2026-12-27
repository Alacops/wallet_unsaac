import 'package:equatable/equatable.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';

/// Nivel de salud financiera según la tasa de ahorro del período.
enum FinancialHealthTier { excellent, good, tight, risk, noData }

/// Indicador de salud financiera calculado en el dominio (Sesión 10, novedad).
///
/// La métrica base es la **tasa de ahorro**: qué parte de los ingresos queda
/// como saldo. Es una medida estándar de educación financiera (saldo ÷ ingresos)
/// y no un invento arbitrario, por eso la app puede explicarla y defenderla.
///
/// Todo se calcula aquí, sin widgets: el anillo animado solo pinta un número ya
/// listo y las pruebas comprueban los umbrales sin levantar la interfaz, igual
/// que el resto del dominio del proyecto.
class FinancialHealth extends Equatable {
  const FinancialHealth({required this.savingsRate, required this.tier});

  /// Tasa de ahorro en tanto por uno. Puede ser negativa si se gasta más de lo
  /// que ingresa. Es [double.nan] cuando no hay datos para calcularla.
  final double savingsRate;

  final FinancialHealthTier tier;

  /// Umbrales de la tasa de ahorro. 20 % o más se considera saludable; por
  /// debajo de cero significa que los egresos superan a los ingresos.
  static const double _excellent = 0.20;
  static const double _good = 0.10;

  factory FinancialHealth.fromSummary(WalletSummary summary) {
    final income = summary.income;
    final expenses = summary.expenses;

    // Sin ingresos ni egresos no hay nada que evaluar.
    if (income <= 0 && expenses <= 0) {
      return const FinancialHealth(
        savingsRate: double.nan,
        tier: FinancialHealthTier.noData,
      );
    }

    // Gastar sin ingresos registrados es el peor escenario posible: tasa -100 %.
    if (income <= 0) {
      return const FinancialHealth(
        savingsRate: -1,
        tier: FinancialHealthTier.risk,
      );
    }

    final rate = (income - expenses) / income;
    final tier = switch (rate) {
      >= _excellent => FinancialHealthTier.excellent,
      >= _good => FinancialHealthTier.good,
      >= 0 => FinancialHealthTier.tight,
      _ => FinancialHealthTier.risk,
    };
    return FinancialHealth(savingsRate: rate, tier: tier);
  }

  bool get hasData => tier != FinancialHealthTier.noData;

  /// Fracción visible del anillo, acotada a [0, 1]. Una tasa negativa deja el
  /// anillo vacío (riesgo); una tasa mayor a 1 no es posible, pero se acota.
  double get ringFraction =>
      hasData ? savingsRate.clamp(0.0, 1.0).toDouble() : 0.0;

  /// Tasa de ahorro redondeada a porcentaje entero, para el centro del anillo.
  int get percent => hasData ? (savingsRate * 100).round() : 0;

  /// Etiqueta corta del nivel.
  String get label => switch (tier) {
    FinancialHealthTier.excellent => 'Excelente',
    FinancialHealthTier.good => 'Buena',
    FinancialHealthTier.tight => 'Ajustada',
    FinancialHealthTier.risk => 'En riesgo',
    FinancialHealthTier.noData => 'Sin datos',
  };

  /// Consejo accionable acorde al nivel.
  String get tip => switch (tier) {
    FinancialHealthTier.excellent =>
      'Ahorras más del 20 % de tus ingresos. Considera destinarlo a una meta.',
    FinancialHealthTier.good =>
      'Buen equilibrio. Intenta acercar tu ahorro al 20 % de tus ingresos.',
    FinancialHealthTier.tight =>
      'Ahorras poco. Revisa tus egresos por categoría en el panel.',
    FinancialHealthTier.risk =>
      'Gastas más de lo que ingresas. Prioriza reducir egresos este mes.',
    FinancialHealthTier.noData =>
      'Registra ingresos y egresos para evaluar tu salud financiera.',
  };

  @override
  List<Object?> get props => [savingsRate, tier];
}
