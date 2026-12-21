import 'package:equatable/equatable.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';

/// Total agregado por categoría para el gráfico circular.
class CategoryTotal extends Equatable {
  const CategoryTotal({
    required this.category,
    required this.total,
    required this.count,
  });

  final String category;
  final double total;
  final int count;

  @override
  List<Object> get props => [category, total, count];
}

/// Ingresos y egresos de un mes para el gráfico de barras.
class MonthlyTotal extends Equatable {
  const MonthlyTotal({
    required this.year,
    required this.month,
    required this.income,
    required this.expenses,
  });

  final int year;
  final int month;
  final double income;
  final double expenses;

  /// Etiqueta corta para el eje del gráfico: `nov 26`, `dic 26`.
  String get label {
    const names = [
      'ene',
      'feb',
      'mar',
      'abr',
      'may',
      'jun',
      'jul',
      'ago',
      'set',
      'oct',
      'nov',
      'dic',
    ];
    return '${names[month - 1]} ${year.toString().substring(2)}';
  }

  @override
  List<Object> get props => [year, month, income, expenses];
}

/// Punto de la serie de saldo acumulado (Reto 1): día y saldo hasta ese día.
class BalancePoint extends Equatable {
  const BalancePoint({required this.date, required this.balance});

  final DateTime date;
  final double balance;

  @override
  List<Object> get props => [date, balance];
}

/// Resultado del panel: indicadores y series agregadas.
///
/// Todo se calcula en el dominio, sin widgets ni Firestore, de modo que las
/// gráficas reciben datos ya listos y las pruebas comprueban los números sin
/// levantar la interfaz.
class DashboardData extends Equatable {
  const DashboardData({
    required this.income,
    required this.expenses,
    required this.balance,
    required this.byCategory,
    required this.byMonth,
    required this.movementCount,
    required this.balanceSeries,
    this.expenseChangePct,
  });

  final double income;
  final double expenses;
  final double balance;
  final List<CategoryTotal> byCategory;
  final List<MonthlyTotal> byMonth;
  final int movementCount;

  /// Reto 1: saldo acumulado día a día en el período filtrado.
  final List<BalancePoint> balanceSeries;

  /// Reto 2: variación porcentual de egresos frente al mes anterior. Es `null`
  /// cuando no hay un mes anterior comparable o cuando sus egresos eran cero
  /// (para no dividir por cero).
  final double? expenseChangePct;

  bool get isEmpty => movementCount == 0;

  @override
  List<Object?> get props => [
    income,
    expenses,
    balance,
    byCategory,
    byMonth,
    movementCount,
    balanceSeries,
    expenseChangePct,
  ];
}

/// Filtros del panel: tipo de movimiento y rango de fechas.
class DashboardFilter extends Equatable {
  const DashboardFilter({this.type, this.from, this.to});

  final MovementType? type;
  final DateTime? from;
  final DateTime? to;

  /// `clearType`/`clearRange` permiten volver un campo a `null`, algo que un
  /// `copyWith` basado solo en `??` no puede hacer.
  DashboardFilter copyWith({
    MovementType? type,
    DateTime? from,
    DateTime? to,
    bool clearType = false,
    bool clearRange = false,
  }) {
    return DashboardFilter(
      type: clearType ? null : (type ?? this.type),
      from: clearRange ? null : (from ?? this.from),
      to: clearRange ? null : (to ?? this.to),
    );
  }

  @override
  List<Object?> get props => [type, from, to];
}

/// Cálculo del panel en el dominio, sin widgets ni Firestore.
///
/// Filtra primero por tipo y rango de fechas; luego agrega. Así los indicadores
/// y las gráficas siempre son coherentes: no se totaliza algo que la gráfica
/// después oculte.
abstract final class DashboardCalculator {
  static DashboardData build(
    WalletSummary summary, {
    MovementType? type,
    DateTime? from,
    DateTime? to,
  }) {
    final filtered = summary.movements.where((movement) {
      if (type != null && movement.type != type) return false;
      if (from != null && movement.date.isBefore(from)) return false;
      if (to != null && movement.date.isAfter(to)) return false;
      return true;
    }).toList();

    var income = 0.0;
    var expenses = 0.0;
    final categoryMap = <String, double>{};
    final categoryCount = <String, int>{};
    final monthIncome = <String, double>{};
    final monthExpenses = <String, double>{};
    final monthKeys = <String, (int, int)>{};

    for (final movement in filtered) {
      if (movement.isIncome) {
        income += movement.amount;
      } else {
        expenses += movement.amount;
      }
      categoryMap.update(
        movement.category,
        (value) => value + movement.amount,
        ifAbsent: () => movement.amount,
      );
      categoryCount.update(
        movement.category,
        (value) => value + 1,
        ifAbsent: () => 1,
      );
      final key = '${movement.date.year}-${movement.date.month}';
      monthKeys[key] = (movement.date.year, movement.date.month);
      if (movement.isIncome) {
        monthIncome.update(
          key,
          (value) => value + movement.amount,
          ifAbsent: () => movement.amount,
        );
      } else {
        monthExpenses.update(
          key,
          (value) => value + movement.amount,
          ifAbsent: () => movement.amount,
        );
      }
    }

    final byCategory =
        categoryMap.entries
            .map(
              (entry) => CategoryTotal(
                category: entry.key,
                total: entry.value,
                count: categoryCount[entry.key] ?? 0,
              ),
            )
            .toList()
          ..sort((a, b) => b.total.compareTo(a.total));

    final byMonth =
        monthKeys.entries
            .map(
              (entry) => MonthlyTotal(
                year: entry.value.$1,
                month: entry.value.$2,
                income: monthIncome[entry.key] ?? 0,
                expenses: monthExpenses[entry.key] ?? 0,
              ),
            )
            .toList()
          ..sort((a, b) {
            final yearCompare = a.year.compareTo(b.year);
            return yearCompare != 0 ? yearCompare : a.month.compareTo(b.month);
          });

    return DashboardData(
      income: income,
      expenses: expenses,
      balance: income - expenses,
      byCategory: byCategory,
      byMonth: byMonth,
      movementCount: filtered.length,
      balanceSeries: _balanceSeries(filtered),
      expenseChangePct: _expenseChangePct(byMonth),
    );
  }

  /// Reto 1: saldo acumulado por día. Agrupa los movimientos filtrados por día,
  /// ordena cronológicamente y acumula el importe con signo.
  static List<BalancePoint> _balanceSeries(List<Movement> filtered) {
    final dayTotals = <DateTime, double>{};
    for (final movement in filtered) {
      final day = DateTime(
        movement.date.year,
        movement.date.month,
        movement.date.day,
      );
      dayTotals.update(
        day,
        (value) => value + movement.signedAmount,
        ifAbsent: () => movement.signedAmount,
      );
    }
    final days = dayTotals.keys.toList()..sort();
    var running = 0.0;
    return [
      for (final day in days)
        BalancePoint(date: day, balance: running += dayTotals[day]!),
    ];
  }

  /// Reto 2: variación porcentual de egresos del último mes frente al anterior.
  /// Devuelve `null` si no hay dos meses o si el mes anterior no tuvo egresos
  /// (división por cero).
  static double? _expenseChangePct(List<MonthlyTotal> byMonth) {
    if (byMonth.length < 2) return null;
    final previous = byMonth[byMonth.length - 2].expenses;
    final current = byMonth[byMonth.length - 1].expenses;
    if (previous == 0) return null;
    return (current - previous) / previous * 100;
  }
}

/// Reto 3: exporta el resumen por categoría a CSV.
///
/// Solo agrega categoría, total y conteo. Nunca exporta datos personales como
/// títulos de movimientos, el `uid` del autor ni los metadatos de auditoría:
/// el panel comparte agregados, no el historial crudo.
abstract final class DashboardCsv {
  static String fromCategories(List<CategoryTotal> categories) {
    final buffer = StringBuffer('categoria,total,movimientos\n');
    for (final category in categories) {
      buffer.writeln(
        '${_escape(category.category)},'
        '${category.total.toStringAsFixed(2)},'
        '${category.count}',
      );
    }
    return buffer.toString();
  }

  /// Entrecomilla los valores que contienen coma, comillas o salto de línea,
  /// según la convención de CSV (RFC 4180).
  static String _escape(String value) {
    if (value.contains(',') || value.contains('"') || value.contains('\n')) {
      return '"${value.replaceAll('"', '""')}"';
    }
    return value;
  }
}
