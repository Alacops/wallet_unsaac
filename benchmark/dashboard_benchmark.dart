// Sesión 9 · Reto 2 — benchmark de DashboardCalculator.build.
//
// Mide el cálculo del panel con 1 000 y 10 000 movimientos para decidir, con
// números, si vale la pena mover el trabajo a un isolate con `compute`.
//
// Ejecutar desde la raíz del proyecto:
//   dart run benchmark/dashboard_benchmark.dart
import 'package:wallet_unsaac/features/dashboard/domain/entities/dashboard_data.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';

const _categories = [
  'Trabajo',
  'Beca',
  'Educación',
  'Transporte',
  'Comida',
  'Alquiler',
  'Salud',
  'Ocio',
];

/// Genera [count] movimientos repartidos en 12 meses y varias categorías, para
/// que el cálculo recorra agregaciones por categoría, por mes y la serie diaria.
WalletSummary _summaryWith(int count) {
  final movements = <Movement>[
    for (var i = 0; i < count; i++)
      Movement(
        id: 'tx-$i',
        title: 'Movimiento $i',
        category: _categories[i % _categories.length],
        amount: 10 + (i % 500),
        type: i.isEven ? MovementType.income : MovementType.expense,
        date: DateTime(2026, 1 + (i % 12), 1 + (i % 27)),
      ),
  ];
  return WalletSummary(movements: movements);
}

/// Promedia el tiempo de [DashboardCalculator.build] sobre [iterations]
/// repeticiones, tras un calentamiento para no medir el JIT.
double _measureMs(WalletSummary summary, int iterations) {
  for (var i = 0; i < 5; i++) {
    DashboardCalculator.build(summary);
  }
  final watch = Stopwatch()..start();
  for (var i = 0; i < iterations; i++) {
    DashboardCalculator.build(summary);
  }
  watch.stop();
  return watch.elapsedMicroseconds / iterations / 1000;
}

void main() {
  const iterations = 50;
  _log('DashboardCalculator.build — $iterations repeticiones por tamaño');
  _log('------------------------------------------------------------');
  for (final count in [100, 1000, 10000]) {
    final summary = _summaryWith(count);
    final ms = _measureMs(summary, iterations);
    _log(
      '${count.toString().padLeft(6)} movimientos  ->  '
      '${ms.toStringAsFixed(3)} ms por cálculo',
    );
  }
  _log('------------------------------------------------------------');
  _log(
    'Referencia: un frame a 60 fps dura 16.67 ms. Si el cálculo queda muy por\n'
    'debajo de ese presupuesto, compute() solo agregaría el costo de arrancar\n'
    'un isolate y serializar la lista, sin beneficio.',
  );
}

void _log(Object message) {
  // ignore: avoid_print
  print(message);
}
