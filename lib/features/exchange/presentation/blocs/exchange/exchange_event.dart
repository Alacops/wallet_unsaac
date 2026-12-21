import 'package:equatable/equatable.dart';

/// Eventos del tipo de cambio (Reto 1).
sealed class ExchangeEvent extends Equatable {
  const ExchangeEvent();
  @override
  List<Object?> get props => const [];
}

final class ExchangeRequested extends ExchangeEvent {
  const ExchangeRequested();
}

final class ExchangeRetryRequested extends ExchangeEvent {
  const ExchangeRetryRequested();
}
