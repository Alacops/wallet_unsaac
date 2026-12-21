import 'package:equatable/equatable.dart';
import 'package:wallet_unsaac/features/exchange/domain/entities/exchange_rate.dart';
import 'package:wallet_unsaac/features/exchange/domain/failures/exchange_failure.dart';

/// Estados del tipo de cambio (Reto 1).
sealed class ExchangeState extends Equatable {
  const ExchangeState();
  @override
  List<Object?> get props => const [];
}

final class ExchangeInitial extends ExchangeState {
  const ExchangeInitial();
}

final class ExchangeLoading extends ExchangeState {
  const ExchangeLoading();
}

final class ExchangeReady extends ExchangeState {
  const ExchangeReady(this.rate);

  final ExchangeRate rate;

  @override
  List<Object?> get props => [rate];
}

final class ExchangeFailure extends ExchangeState {
  const ExchangeFailure(this.message, this.reason);

  final String message;
  final ExchangeFailureReason reason;

  @override
  List<Object?> get props => [message, reason];
}
