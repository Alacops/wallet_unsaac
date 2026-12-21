import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:wallet_unsaac/features/exchange/data/repositories/er_api_exchange_repository.dart';
import 'package:wallet_unsaac/features/exchange/domain/failures/exchange_failure.dart';

const _json = {
  'result': 'success',
  'base_code': 'USD',
  'time_last_update_unix': 1764460800,
  'rates': {'PEN': 3.751, 'BRL': 5.2},
};

ErApiExchangeRepository _repository(MockClient client, {int retries = 1}) {
  return ErApiExchangeRepository(
    client: client,
    endpoint: Uri.parse('https://example.test/v6/latest/USD'),
    timeout: const Duration(milliseconds: 120),
    maxRetries: retries,
    retryDelay: Duration.zero,
  );
}

void main() {
  group('ErApiExchangeRepository', () {
    test('decodifica el tipo de cambio USD→PEN', () async {
      final client = MockClient(
        (_) async => http.Response(jsonEncode(_json), 200),
      );
      final rate = await _repository(client).fetchUsdToPen();

      expect(rate.base, 'USD');
      expect(rate.quote, 'PEN');
      expect(rate.rate, 3.751);
    });

    test('reintenta un 500 y luego falla con error de servidor', () async {
      var calls = 0;
      final client = MockClient((_) async {
        calls++;
        return http.Response('error', 500);
      });

      await expectLater(
        _repository(client).fetchUsdToPen(),
        throwsA(
          isA<ExchangeException>().having(
            (error) => error.reason,
            'reason',
            ExchangeFailureReason.server,
          ),
        ),
      );
      expect(calls, 2);
    });

    test('traduce una respuesta sin éxito como formato inválido', () async {
      final client = MockClient(
        (_) async => http.Response(
          jsonEncode({'result': 'error', 'error-type': 'unsupported-code'}),
          200,
        ),
      );

      await expectLater(
        _repository(client).fetchUsdToPen(),
        throwsA(
          isA<ExchangeException>().having(
            (error) => error.reason,
            'reason',
            ExchangeFailureReason.invalidResponse,
          ),
        ),
      );
    });

    test('traduce una falla de red', () async {
      final client = MockClient((_) async {
        throw http.ClientException('sin red');
      });

      await expectLater(
        _repository(client, retries: 0).fetchUsdToPen(),
        throwsA(
          isA<ExchangeException>().having(
            (error) => error.reason,
            'reason',
            ExchangeFailureReason.network,
          ),
        ),
      );
    });
  });
}
