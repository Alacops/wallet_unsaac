import 'package:wallet_unsaac/features/exchange/domain/entities/exchange_rate.dart';
import 'package:wallet_unsaac/features/exchange/domain/failures/exchange_failure.dart';
import 'package:wallet_unsaac/features/exchange/domain/repositories/exchange_repository.dart';

/// Doble del repositorio del tipo de cambio para bloc y widget (Reto 1).
class FakeExchangeRepository implements ExchangeRepository {
  FakeExchangeRepository({this.result, this.error});

  ExchangeRate? result;
  ExchangeException? error;
  int calls = 0;

  @override
  Future<ExchangeRate> fetchUsdToPen() async {
    calls++;
    if (result != null) return result!;
    throw error ??
        const ExchangeException(
          ExchangeFailureReason.unknown,
          ExchangeMessages.unknown,
        );
  }
}
