import 'package:wallet_unsaac/features/exchange/domain/entities/exchange_rate.dart';
import 'package:wallet_unsaac/features/exchange/domain/failures/exchange_failure.dart';

/// Traduce el JSON de open.er-api.com a [ExchangeRate] (Reto 1).
///
/// Respuesta esperada:
/// `{"result":"success","base_code":"USD","time_last_update_unix":1700000000,
///   "rates":{"PEN":3.75,...}}`.
abstract final class ErApiMapper {
  static ExchangeRate fromJson(
    Map<String, dynamic> json, {
    String quote = 'PEN',
  }) {
    final result = json['result'];
    final base = json['base_code'];
    final rates = json['rates'];
    if (result != 'success' || base is! String || rates is! Map) {
      throw const ExchangeException(
        ExchangeFailureReason.invalidResponse,
        ExchangeMessages.invalidResponse,
      );
    }
    final rate = rates[quote];
    if (rate is! num) {
      throw const ExchangeException(
        ExchangeFailureReason.invalidResponse,
        ExchangeMessages.invalidResponse,
      );
    }
    final unix = json['time_last_update_unix'];
    final date = unix is num
        ? DateTime.fromMillisecondsSinceEpoch(
            unix.toInt() * 1000,
            isUtc: true,
          ).toLocal()
        : DateTime.now();
    return ExchangeRate(
      base: base,
      quote: quote,
      rate: rate.toDouble(),
      date: date,
    );
  }
}
