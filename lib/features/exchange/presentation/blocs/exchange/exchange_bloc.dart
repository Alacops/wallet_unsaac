// ignore_for_file: prefer_initializing_formals
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wallet_unsaac/features/exchange/domain/failures/exchange_failure.dart';
import 'package:wallet_unsaac/features/exchange/domain/repositories/exchange_repository.dart';
import 'package:wallet_unsaac/features/exchange/presentation/blocs/exchange/exchange_event.dart';
import 'package:wallet_unsaac/features/exchange/presentation/blocs/exchange/exchange_state.dart';

/// Bloc del tipo de cambio (Reto 1).
///
/// Mismo patrón que el clima: emite `Loading`, pide al repositorio y emite
/// `Ready` o `Failure`. No rompe la primera fuente ni el CRUD.
class ExchangeBloc extends Bloc<ExchangeEvent, ExchangeState> {
  ExchangeBloc({required ExchangeRepository repository})
    : _repository = repository,
      super(const ExchangeInitial()) {
    on<ExchangeRequested>(_onRequested);
    on<ExchangeRetryRequested>(_onRequested);
  }

  final ExchangeRepository _repository;

  Future<void> _onRequested(
    ExchangeEvent event,
    Emitter<ExchangeState> emit,
  ) async {
    if (state is ExchangeLoading) return;
    emit(const ExchangeLoading());
    try {
      final rate = await _repository.fetchUsdToPen();
      if (emit.isDone) return;
      emit(ExchangeReady(rate));
    } on ExchangeException catch (error) {
      if (emit.isDone) return;
      emit(ExchangeFailure(error.message, error.reason));
    } on Exception {
      if (emit.isDone) return;
      emit(
        const ExchangeFailure(
          ExchangeMessages.unknown,
          ExchangeFailureReason.unknown,
        ),
      );
    }
  }
}
