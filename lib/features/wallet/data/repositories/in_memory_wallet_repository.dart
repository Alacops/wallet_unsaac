import 'dart:async';

import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';

/// Implementación de demostración con datos en memoria.
///
/// Simula latencia de red para que la interfaz muestre un estado de carga real.
/// No guarda cambios en disco: los datos se reinician al cerrar la aplicación.
/// Esta clase es la única que conoce el almacenamiento; el bloc solo ve el
/// contrato [WalletRepository].
///
/// Desde la Sesión 5 emite por un `StreamController.broadcast` el estado
/// inicial y luego cada cambio: es la base del modo local y de las pruebas de
/// [watchSummary] sin Firebase. La lista interna puede contener movimientos con
/// `deletedAt` (Reto 2), pero el resumen solo expone los activos.
class InMemoryWalletRepository implements WalletRepository {
  InMemoryWalletRepository({
    this.latency = const Duration(milliseconds: 350),
    List<Movement>? movements,
  }) : _movements = List<Movement>.of(movements ?? _demoMovements);

  final Duration latency;

  /// Lista propia y mutable. Se copia la semilla para no modificar la lista
  /// de demostración ni la que recibe una prueba.
  final List<Movement> _movements;

  final StreamController<WalletSummary> _changes =
      StreamController<WalletSummary>.broadcast();

  @override
  Future<WalletSummary> loadSummary() async {
    await _simulateNetwork();
    return _snapshot();
  }

  @override
  Stream<WalletSummary> watchSummary() async* {
    yield _snapshot();
    yield* _changes.stream;
  }

  @override
  Stream<WalletSummary> watchMonth(DateTime month) async* {
    yield _monthSnapshot(month);
    yield* _changes.stream.map((_) => _monthSnapshot(month));
  }

  @override
  Future<WalletSummary> addMovement(Movement movement) async {
    await _simulateNetwork();
    _movements.add(movement);
    return _emit();
  }

  @override
  Future<WalletSummary> updateMovement(Movement movement) async {
    await _simulateNetwork();
    final index = _movements.indexWhere((item) => item.id == movement.id);
    if (index != -1) {
      _movements[index] = movement;
    }
    return _emit();
  }

  @override
  Future<WalletSummary> removeMovement(String movementId) async {
    await _simulateNetwork();
    _movements.removeWhere((movement) => movement.id == movementId);
    return _emit();
  }

  @override
  Future<WalletSummary> softDelete(String movementId) async {
    await _simulateNetwork();
    final index = _movements.indexWhere((item) => item.id == movementId);
    if (index != -1) {
      _movements[index] = _movements[index].copyWith(
        deletedAt: DateTime.now(),
      );
    }
    return _emit();
  }

  @override
  Future<WalletSummary> restore(String movementId) async {
    await _simulateNetwork();
    final index = _movements.indexWhere((item) => item.id == movementId);
    if (index != -1) {
      // Reto 3: reconstruir el movimiento sin `deletedAt`. `copyWith` no puede
      // volver un campo a null, así que se reemplaza por una copia explícita.
      final movement = _movements[index];
      _movements[index] = Movement(
        id: movement.id,
        title: movement.title,
        category: movement.category,
        amount: movement.amount,
        type: movement.type,
        date: movement.date,
        createdAt: movement.createdAt,
        updatedAt: movement.updatedAt,
        createdBy: movement.createdBy,
      );
    }
    return _emit();
  }

  @override
  Future<List<Movement>> loadTrash() async {
    await _simulateNetwork();
    return List<Movement>.unmodifiable(
      _movements.where((movement) => !movement.isActive),
    );
  }

  @override
  Future<WalletSummary> clearMovements() async {
    await _simulateNetwork();
    _movements.clear();
    return _emit();
  }

  /// Cierra el canal de cambios cuando la instancia deja de usarse.
  Future<void> dispose() => _changes.close();

  Future<void> _simulateNetwork() async {
    if (latency > Duration.zero) {
      await Future<void>.delayed(latency);
    }
  }

  /// Publica el resumen actual en el stream y lo devuelve, para que las
  /// operaciones mantengan su contrato `Future<WalletSummary>`.
  WalletSummary _emit() {
    final summary = _snapshot();
    if (!_changes.isClosed) {
      _changes.add(summary);
    }
    return summary;
  }

  /// Entrega una vista inmutable y solo con los movimientos activos: el bloc y
  /// la interfaz no pueden alterar la lista interna del repositorio.
  WalletSummary _snapshot() => WalletSummary(
    movements: List<Movement>.unmodifiable(
      _movements.where((movement) => movement.isActive),
    ),
  );

  /// Resumen con solo los movimientos activos del mes indicado (Reto 1).
  WalletSummary _monthSnapshot(DateTime month) {
    final start = DateTime(month.year, month.month);
    final end = DateTime(month.year, month.month + 1);
    final selected = _movements.where(
      (movement) =>
          movement.isActive &&
          !movement.date.isBefore(start) &&
          movement.date.isBefore(end),
    );
    return WalletSummary(movements: List<Movement>.unmodifiable(selected));
  }

  static final List<Movement> _demoMovements = <Movement>[
    Movement(
      id: 'tx-001',
      title: 'Sueldo de prácticas',
      category: 'Trabajo',
      amount: 1200,
      type: MovementType.income,
      date: DateTime(2026, 11, 2),
    ),
    Movement(
      id: 'tx-002',
      title: 'Beca de comedor',
      category: 'Beca',
      amount: 450,
      type: MovementType.income,
      date: DateTime(2026, 11, 3),
    ),
    Movement(
      id: 'tx-003',
      title: 'Venta de apuntes',
      category: 'Ingreso extra',
      amount: 120,
      type: MovementType.income,
      date: DateTime(2026, 11, 5),
    ),
    Movement(
      id: 'tx-004',
      title: 'Pensión universitaria',
      category: 'Educación',
      amount: 350,
      type: MovementType.expense,
      date: DateTime(2026, 11, 4),
    ),
    Movement(
      id: 'tx-005',
      title: 'Pasajes al campus',
      category: 'Transporte',
      amount: 48,
      type: MovementType.expense,
      date: DateTime(2026, 11, 6),
    ),
    Movement(
      id: 'tx-006',
      title: 'Almuerzo en el comedor',
      category: 'Alimentación',
      amount: 7.50,
      type: MovementType.expense,
      date: DateTime(2026, 11, 6),
    ),
    Movement(
      id: 'tx-007',
      title: 'Plan de internet',
      category: 'Servicios',
      amount: 89.90,
      type: MovementType.expense,
      date: DateTime(2026, 11, 7),
    ),
  ];
}
