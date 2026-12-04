import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movement_filter.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';

/// Semilla mínima y determinista: dos movimientos, un ingreso y un egreso.
final Movement _income = Movement(
  id: 'tx-001',
  title: 'Sueldo de prácticas',
  category: 'Trabajo',
  amount: 1200,
  type: MovementType.income,
  date: DateTime(2026, 11, 2),
);

final Movement _expense = Movement(
  id: 'tx-002',
  title: 'Pasajes al campus',
  category: 'Transporte',
  amount: 48,
  type: MovementType.expense,
  date: DateTime(2026, 11, 6),
);

final List<Movement> _seed = <Movement>[_income, _expense];

final Movement _newMovement = Movement(
  id: 'tx-003',
  title: 'Almuerzo en el comedor',
  category: 'Alimentación',
  amount: 7.50,
  type: MovementType.expense,
  date: DateTime(2026, 11, 7),
);

MovementsBloc _buildBloc() {
  return MovementsBloc(
    repository: InMemoryWalletRepository(
      latency: Duration.zero,
      movements: _seed,
    ),
  );
}

/// Repositorio que falla en todas las operaciones. Sirve para probar los
/// estados de error sin depender de la red ni de Firebase.
class _FailingRepository implements WalletRepository {
  @override
  Future<WalletSummary> loadSummary() async {
    throw Exception('Servicio no disponible');
  }

  @override
  Stream<WalletSummary> watchSummary() =>
      Stream<WalletSummary>.error(Exception('Servicio no disponible'));

  @override
  Stream<WalletSummary> watchMonth(DateTime month) =>
      Stream<WalletSummary>.error(Exception('Servicio no disponible'));

  @override
  Future<WalletSummary> addMovement(Movement movement) async {
    throw Exception('Servicio no disponible');
  }

  @override
  Future<WalletSummary> updateMovement(Movement movement) async {
    throw Exception('Servicio no disponible');
  }

  @override
  Future<WalletSummary> removeMovement(String movementId) async {
    throw Exception('Servicio no disponible');
  }

  @override
  Future<WalletSummary> softDelete(String movementId) async {
    throw Exception('Servicio no disponible');
  }

  @override
  Future<WalletSummary> restore(String movementId) async {
    throw Exception('Servicio no disponible');
  }

  @override
  Future<List<Movement>> loadTrash() async {
    throw Exception('Servicio no disponible');
  }

  @override
  Future<WalletSummary> clearMovements() async {
    throw Exception('Servicio no disponible');
  }
}

/// Repositorio cuyo `watchSummary` emite lo que se le vaya empujando por un
/// controlador, para probar la lectura reactiva del bloc (Sesión 6). El update
/// falla a propósito, para probar el rollback optimista (Reto 1).
class _ControlledRepository implements WalletRepository {
  _ControlledRepository(this._controller);

  final StreamController<WalletSummary> _controller;

  @override
  Stream<WalletSummary> watchSummary() => _controller.stream;

  @override
  Future<WalletSummary> updateMovement(Movement movement) async {
    throw Exception('Servicio no disponible');
  }

  @override
  Future<WalletSummary> loadSummary() async =>
      throw UnimplementedError();
  @override
  Stream<WalletSummary> watchMonth(DateTime month) =>
      const Stream<WalletSummary>.empty();
  @override
  Future<WalletSummary> addMovement(Movement movement) async =>
      throw UnimplementedError();
  @override
  Future<WalletSummary> removeMovement(String movementId) async =>
      throw UnimplementedError();
  @override
  Future<WalletSummary> softDelete(String movementId) async =>
      throw UnimplementedError();
  @override
  Future<WalletSummary> restore(String movementId) async =>
      throw UnimplementedError();
  @override
  Future<List<Movement>> loadTrash() async => const <Movement>[];
  @override
  Future<WalletSummary> clearMovements() async => throw UnimplementedError();
}

void main() {
  group('MovementsBloc', () {
    test('inicia en MovementsInitial', () {
      final bloc = _buildBloc();
      expect(bloc.state, const MovementsInitial());
      addTearDown(bloc.close);
    });

    blocTest<MovementsBloc, MovementsState>(
      'emite [cargando, listo] al iniciar',
      build: _buildBloc,
      act: (bloc) => bloc.add(const MovementsStarted()),
      expect: () => [
        const MovementsLoading(),
        MovementsReady(WalletSummary(movements: _seed)),
      ],
    );

    blocTest<MovementsBloc, MovementsState>(
      'emite el resumen con el movimiento nuevo al agregar',
      build: _buildBloc,
      act: (bloc) => bloc.add(MovementAdded(_newMovement)),
      expect: () => [
        MovementsReady(WalletSummary(movements: [..._seed, _newMovement])),
      ],
    );

    blocTest<MovementsBloc, MovementsState>(
      'edita un movimiento conservando su posición y recalcula el saldo (Reto 1)',
      build: _buildBloc,
      act: (bloc) =>
          bloc.add(MovementUpdated(_income.copyWith(amount: 1500))),
      expect: () => [
        MovementsReady(
          WalletSummary(movements: [_income.copyWith(amount: 1500), _expense]),
        ),
      ],
    );

    blocTest<MovementsBloc, MovementsState>(
      'al agregar sobre una lista visible marca isSaving y luego lo libera (Reto 2)',
      build: _buildBloc,
      seed: () => MovementsReady(WalletSummary(movements: _seed)),
      act: (bloc) => bloc.add(MovementAdded(_newMovement)),
      expect: () => [
        MovementsReady(WalletSummary(movements: _seed), isSaving: true),
        MovementsReady(
          WalletSummary(movements: [..._seed, _newMovement]),
        ),
      ],
    );

    blocTest<MovementsBloc, MovementsState>(
      'emite el resumen sin el movimiento al eliminar',
      build: _buildBloc,
      act: (bloc) => bloc.add(const MovementRemoved('tx-001')),
      expect: () => [
        MovementsReady(WalletSummary(movements: [_expense])),
      ],
    );

    blocTest<MovementsBloc, MovementsState>(
      'no emite si el resumen no cambia',
      build: _buildBloc,
      seed: () => MovementsReady(WalletSummary(movements: _seed)),
      act: (bloc) => bloc.add(const MovementRemoved('tx-inexistente')),
      expect: () => <MovementsState>[],
    );

    blocTest<MovementsBloc, MovementsState>(
      'vacía el historial con MovementsCleared',
      build: _buildBloc,
      act: (bloc) => bloc.add(const MovementsCleared()),
      expect: () => [const MovementsReady(WalletSummary(movements: []))],
    );

    blocTest<MovementsBloc, MovementsState>(
      'filtra ingresos sin cambiar el resumen ni el saldo (Reto 4)',
      build: _buildBloc,
      seed: () => MovementsReady(WalletSummary(movements: _seed)),
      act: (bloc) =>
          bloc.add(const MovementsFilterChanged(MovementFilter.income)),
      expect: () => [
        MovementsReady(
          WalletSummary(movements: _seed),
          filter: MovementFilter.income,
        ),
      ],
      verify: (bloc) {
        final state = bloc.state as MovementsReady;
        expect(state.visibleMovements, [_income]);
        expect(state.summary.balance, closeTo(1152, 0.001));
      },
    );

    blocTest<MovementsBloc, MovementsState>(
      'filtra egresos y muestra solo los gastos (Reto 4)',
      build: _buildBloc,
      seed: () => MovementsReady(WalletSummary(movements: _seed)),
      act: (bloc) =>
          bloc.add(const MovementsFilterChanged(MovementFilter.expense)),
      verify: (bloc) {
        final state = bloc.state as MovementsReady;
        expect(state.filter, MovementFilter.expense);
        expect(state.visibleMovements, [_expense]);
      },
    );

    blocTest<MovementsBloc, MovementsState>(
      'el filtro "todos" muestra la lista completa (Reto 4)',
      build: _buildBloc,
      seed: () => MovementsReady(
        WalletSummary(movements: _seed),
        filter: MovementFilter.income,
      ),
      act: (bloc) =>
          bloc.add(const MovementsFilterChanged(MovementFilter.all)),
      verify: (bloc) {
        final state = bloc.state as MovementsReady;
        expect(state.visibleMovements, _seed);
      },
    );

    blocTest<MovementsBloc, MovementsState>(
      'emite carga y error cuando falla la lectura',
      build: () => MovementsBloc(repository: _FailingRepository()),
      act: (bloc) => bloc.add(const MovementsStarted()),
      expect: () => [
        const MovementsLoading(),
        const MovementsFailure(MovementsBloc.loadFailureMessage),
      ],
    );

    blocTest<MovementsBloc, MovementsState>(
      'emite error cuando falla el alta',
      build: () => MovementsBloc(repository: _FailingRepository()),
      act: (bloc) => bloc.add(MovementAdded(_newMovement)),
      expect: () =>
          [const MovementsFailure(MovementsBloc.addFailureMessage)],
    );

    blocTest<MovementsBloc, MovementsState>(
      'un fallo de alta sobre una lista visible la conserva con mensaje (Reto 3)',
      build: () => MovementsBloc(repository: _FailingRepository()),
      seed: () => MovementsReady(WalletSummary(movements: _seed)),
      act: (bloc) => bloc.add(MovementAdded(_newMovement)),
      expect: () => [
        MovementsReady(WalletSummary(movements: _seed), isSaving: true),
        MovementsReady(
          WalletSummary(movements: _seed),
          errorMessage: MovementsBloc.addFailureMessage,
        ),
      ],
    );

    blocTest<MovementsBloc, MovementsState>(
      'emite error cuando falla la eliminación',
      build: () => MovementsBloc(repository: _FailingRepository()),
      act: (bloc) => bloc.add(const MovementRemoved('tx-001')),
      expect: () => [
        const MovementsFailure(MovementsBloc.removeFailureMessage),
      ],
    );

    // --- Sesión 6: lectura reactiva y retos de ampliación ---

    blocTest<MovementsBloc, MovementsState>(
      'la lectura es reactiva: refleja cada emisión del stream (Sesión 6)',
      build: () {
        final controller = StreamController<WalletSummary>();
        addTearDown(controller.close);
        reactiveController = controller;
        return MovementsBloc(repository: _ControlledRepository(controller));
      },
      act: (bloc) async {
        bloc.add(const MovementsStarted());
        await Future<void>.delayed(Duration.zero);
        reactiveController.add(WalletSummary(movements: _seed));
        await Future<void>.delayed(Duration.zero);
        reactiveController.add(WalletSummary(movements: [_income]));
      },
      expect: () => [
        const MovementsLoading(),
        MovementsReady(WalletSummary(movements: _seed)),
        MovementsReady(WalletSummary(movements: [_income])),
      ],
    );

    blocTest<MovementsBloc, MovementsState>(
      'la edición optimista refleja el cambio y revierte si falla (Reto 1)',
      build: () => MovementsBloc(repository: _UpdateFailingRepository()),
      seed: () => MovementsReady(WalletSummary(movements: _seed)),
      act: (bloc) => bloc.add(MovementUpdated(_income.copyWith(amount: 9999))),
      expect: () => [
        // Optimista: la lista refleja el cambio de inmediato.
        MovementsReady(
          WalletSummary(movements: [_income.copyWith(amount: 9999), _expense]),
        ),
        // Rollback: vuelve al resumen anterior y adjunta el mensaje.
        MovementsReady(
          WalletSummary(movements: _seed),
          errorMessage: MovementsBloc.updateFailureMessage,
        ),
      ],
    );

    blocTest<MovementsBloc, MovementsState>(
      'la búsqueda filtra por título o categoría sin tocar el saldo (Reto 2)',
      build: _buildBloc,
      seed: () => MovementsReady(WalletSummary(movements: _seed)),
      act: (bloc) => bloc.add(const MovementsSearchChanged('pasajes')),
      verify: (bloc) {
        final state = bloc.state as MovementsReady;
        expect(state.query, 'pasajes');
        expect(state.visibleMovements, [_expense]);
        expect(state.summary.balance, closeTo(1152, 0.001));
      },
    );

    blocTest<MovementsBloc, MovementsState>(
      'enviar a la papelera quita el movimiento de la lista activa (Reto 3)',
      build: _buildBloc,
      act: (bloc) => bloc.add(const MovementTrashed('tx-001')),
      expect: () => [
        MovementsReady(WalletSummary(movements: [_expense])),
      ],
    );

    blocTest<MovementsBloc, MovementsState>(
      'restaurar devuelve el movimiento de la papelera a la lista (Reto 3)',
      build: _buildBloc,
      act: (bloc) async {
        bloc.add(const MovementTrashed('tx-001'));
        await bloc.stream.firstWhere((state) => state is MovementsReady);
        bloc.add(const MovementRestored('tx-001'));
      },
      expect: () => [
        MovementsReady(WalletSummary(movements: [_expense])),
        MovementsReady(WalletSummary(movements: _seed)),
      ],
    );
  });
}

/// Referencia al controlador de la prueba reactiva, para empujar emisiones
/// desde `act` después de que `build` lo crea.
late StreamController<WalletSummary> reactiveController;

/// Repositorio que falla solo en `updateMovement`, para probar el rollback de la
/// edición optimista (Reto 1) sin depender de un stream.
class _UpdateFailingRepository implements WalletRepository {
  @override
  Future<WalletSummary> updateMovement(Movement movement) async {
    throw Exception('Servicio no disponible');
  }

  @override
  Future<WalletSummary> loadSummary() async =>
      WalletSummary(movements: _seed);
  @override
  Stream<WalletSummary> watchSummary() =>
      Stream<WalletSummary>.value(WalletSummary(movements: _seed));
  @override
  Stream<WalletSummary> watchMonth(DateTime month) =>
      Stream<WalletSummary>.value(WalletSummary(movements: _seed));
  @override
  Future<WalletSummary> addMovement(Movement movement) async =>
      WalletSummary(movements: _seed);
  @override
  Future<WalletSummary> removeMovement(String movementId) async =>
      WalletSummary(movements: _seed);
  @override
  Future<WalletSummary> softDelete(String movementId) async =>
      WalletSummary(movements: _seed);
  @override
  Future<WalletSummary> restore(String movementId) async =>
      WalletSummary(movements: _seed);
  @override
  Future<List<Movement>> loadTrash() async => const <Movement>[];
  @override
  Future<WalletSummary> clearMovements() async =>
      const WalletSummary(movements: []);
}
