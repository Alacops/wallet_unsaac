import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movement_filter.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_state.dart';

/// Bloc que gobierna el resumen de movimientos de Wallet UNSAAC.
///
/// Recibe intenciones ([MovementsEvent]), consulta el repositorio y emite
/// estados ([MovementsState]). No conoce widgets, `BuildContext` ni Firebase:
/// esa separación permite probarlo con `blocTest` en milisegundos.
///
/// Desde la Sesión 6 la lectura es **reactiva**: [MovementsStarted] se suscribe
/// a `watchSummary()` con `emit.forEach`, de modo que la lista reacciona a cada
/// cambio confirmado por el repositorio (en Firestore, por `snapshots()`). Las
/// escrituras llaman al repositorio y el resumen resultante llega por el stream;
/// la edición además es **optimista** (Reto 1): refleja el cambio de inmediato y
/// revierte si el repositorio falla.
class MovementsBloc extends Bloc<MovementsEvent, MovementsState> {
  MovementsBloc({required this.repository}) : super(const MovementsInitial()) {
    on<MovementsStarted>(_onStarted);
    on<MovementAdded>(_onAdded);
    on<MovementUpdated>(_onUpdated);
    on<MovementRemoved>(_onRemoved);
    on<MovementTrashed>(_onTrashed);
    on<MovementRestored>(_onRestored);
    on<MovementsCleared>(_onCleared);
    on<MovementsFilterChanged>(_onFilterChanged);
    on<MovementsSearchChanged>(_onSearchChanged);
  }

  final WalletRepository repository;

  /// Mensajes estables que la interfaz puede mostrar tal cual. Al vivir en el
  /// bloc, las pruebas verifican el texto sin duplicarlo.
  static const String loadFailureMessage =
      'No se pudieron cargar los movimientos.';
  static const String addFailureMessage = 'No se pudo registrar el movimiento.';
  static const String updateFailureMessage =
      'No se pudo actualizar el movimiento.';
  static const String removeFailureMessage =
      'No se pudo eliminar el movimiento.';
  static const String trashFailureMessage =
      'No se pudo enviar el movimiento a la papelera.';
  static const String restoreFailureMessage =
      'No se pudo restaurar el movimiento.';
  static const String clearFailureMessage = 'No se pudo vaciar el historial.';

  /// Lectura reactiva (Sesión 6): se suscribe a `watchSummary()` y emite un
  /// nuevo [MovementsReady] con cada emisión. Conserva el filtro por tipo y el
  /// texto de búsqueda de la vista actual; el stream es la fuente de verdad, así
  /// que cada emisión libera `isSaving` y limpia el mensaje de error transitorio.
  Future<void> _onStarted(
    MovementsStarted event,
    Emitter<MovementsState> emit,
  ) async {
    if (emit.isDone) return;
    emit(const MovementsLoading());
    await emit.forEach<WalletSummary>(
      repository.watchSummary(),
      onData: (summary) {
        final current = state;
        return MovementsReady(
          summary,
          filter: current is MovementsReady
              ? current.filter
              : MovementFilter.all,
          query: current is MovementsReady ? current.query : '',
        );
      },
      onError: (error, stackTrace) =>
          const MovementsFailure(loadFailureMessage),
    );
  }

  Future<void> _onAdded(
    MovementAdded event,
    Emitter<MovementsState> emit,
  ) async {
    // Reto 2: si ya hay una lista visible, se marca el guardado en curso sin
    // reemplazarla por un indicador de pantalla completa.
    final current = state;
    if (current is MovementsReady) {
      emit(current.copyWith(isSaving: true));
    }
    await _execute(
      emit,
      addFailureMessage,
      () => repository.addMovement(event.movement),
    );
  }

  /// Edición optimista (Sesión 6 · Reto 1): refleja el cambio en la lista visible
  /// de inmediato, envía la escritura y, si falla, revierte al resumen anterior
  /// con un mensaje transitorio. Así la interfaz nunca queda con un dato falso.
  Future<void> _onUpdated(
    MovementUpdated event,
    Emitter<MovementsState> emit,
  ) async {
    final current = state;
    if (current is! MovementsReady) {
      // Sin lista visible todavía: comportamiento pesimista simple.
      await _execute(
        emit,
        updateFailureMessage,
        () => repository.updateMovement(event.movement),
      );
      return;
    }
    final optimistic = current.summary.movements
        .map(
          (movement) =>
              movement.id == event.movement.id ? event.movement : movement,
        )
        .toList(growable: false);
    emit(current.copyWith(summary: WalletSummary(movements: optimistic)));
    try {
      await repository.updateMovement(event.movement);
      // El resumen confirmado llega por el stream de `watchSummary()`.
    } on Exception {
      if (emit.isDone) return;
      // Rollback: vuelve al resumen anterior y avisa con un mensaje.
      emit(current.copyWith(errorMessage: updateFailureMessage));
    }
  }

  Future<void> _onRemoved(MovementRemoved event, Emitter<MovementsState> emit) {
    return _execute(
      emit,
      removeFailureMessage,
      () => repository.removeMovement(event.movementId),
    );
  }

  /// Reto 3: envía el movimiento a la papelera (borrado lógico). Se puede
  /// restaurar después sin perder el identificador.
  Future<void> _onTrashed(MovementTrashed event, Emitter<MovementsState> emit) {
    return _execute(
      emit,
      trashFailureMessage,
      () => repository.softDelete(event.movementId),
    );
  }

  /// Reto 3: restaura un movimiento de la papelera; vuelve a la lista activa.
  Future<void> _onRestored(
    MovementRestored event,
    Emitter<MovementsState> emit,
  ) {
    return _execute(
      emit,
      restoreFailureMessage,
      () => repository.restore(event.movementId),
    );
  }

  Future<void> _onCleared(
    MovementsCleared event,
    Emitter<MovementsState> emit,
  ) {
    return _execute(emit, clearFailureMessage, repository.clearMovements);
  }

  /// Reto 4: el filtro por tipo solo cambia la vista. Si no hay lista visible,
  /// se ignora.
  void _onFilterChanged(
    MovementsFilterChanged event,
    Emitter<MovementsState> emit,
  ) {
    final current = state;
    if (current is MovementsReady) {
      emit(current.copyWith(filter: event.filter));
    }
  }

  /// Sesión 6 · Reto 2: la búsqueda por texto solo cambia la vista. No toca el
  /// repositorio ni el saldo; filtra por título o categoría.
  void _onSearchChanged(
    MovementsSearchChanged event,
    Emitter<MovementsState> emit,
  ) {
    final current = state;
    if (current is MovementsReady) {
      emit(current.copyWith(query: event.query));
    }
  }

  /// Patrón común de las operaciones de escritura: ejecutar y dejar que el
  /// resumen resultante se emita, o emitir un estado de error. La interfaz nunca
  /// ve la excepción original: ve un mensaje que puede mostrar.
  ///
  /// `emit.isDone` se comprueba después de cada `await` porque el bloc pudo
  /// cerrarse mientras la operación estaba en curso; emitir en ese momento
  /// lanzaría un `StateError`.
  Future<void> _execute(
    Emitter<MovementsState> emit,
    String failureMessage,
    Future<WalletSummary> Function() operation,
  ) async {
    if (emit.isDone) return;
    try {
      final summary = await operation();
      if (emit.isDone) return;
      final current = state;
      // Conserva el filtro y la búsqueda de la vista actual; el stream de
      // `watchSummary()` emitirá el mismo resumen y el bloc lo deduplica.
      if (current is MovementsReady) {
        emit(current.copyWith(summary: summary, isSaving: false));
      } else {
        emit(MovementsReady(summary));
      }
    } on Exception {
      if (emit.isDone) return;
      // Reto 3: si ya hay una lista visible, el error no la reemplaza: se
      // conserva el resumen y se adjunta un mensaje transitorio para el
      // SnackBar. Solo el fallo de carga inicial llega a MovementsFailure.
      final current = state;
      if (current is MovementsReady) {
        emit(current.copyWith(isSaving: false, errorMessage: failureMessage));
      } else {
        emit(MovementsFailure(failureMessage));
      }
    }
  }
}
