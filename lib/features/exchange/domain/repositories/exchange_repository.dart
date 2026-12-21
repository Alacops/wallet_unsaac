import 'package:wallet_unsaac/features/exchange/domain/entities/exchange_rate.dart';

/// Contrato de la fuente de tipo de cambio (Reto 1).
abstract interface class ExchangeRepository {
  Future<ExchangeRate> fetchUsdToPen();
}
