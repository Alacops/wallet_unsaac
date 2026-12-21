import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/exchange/domain/entities/exchange_rate.dart';
import 'package:wallet_unsaac/features/exchange/domain/failures/exchange_failure.dart';
import 'package:wallet_unsaac/features/exchange/presentation/blocs/exchange/exchange_bloc.dart';
import 'package:wallet_unsaac/features/exchange/presentation/blocs/exchange/exchange_event.dart';
import 'package:wallet_unsaac/features/exchange/presentation/blocs/exchange/exchange_state.dart';

import 'helpers/fake_exchange_repository.dart';

final ExchangeRate _rate = ExchangeRate(
  base: 'USD',
  quote: 'PEN',
  rate: 3.751,
  date: DateTime(2026, 11, 30),
);

void main() {
  group('ExchangeBloc', () {
    blocTest<ExchangeBloc, ExchangeState>(
      'consulta y emite carga y tipo de cambio',
      build: () => ExchangeBloc(
        repository: FakeExchangeRepository(result: _rate),
      ),
      act: (bloc) => bloc.add(const ExchangeRequested()),
      expect: () => [const ExchangeLoading(), ExchangeReady(_rate)],
    );

    blocTest<ExchangeBloc, ExchangeState>(
      'emite error traducido cuando el servicio falla',
      build: () => ExchangeBloc(
        repository: FakeExchangeRepository(
          error: const ExchangeException(
            ExchangeFailureReason.server,
            ExchangeMessages.server,
          ),
        ),
      ),
      act: (bloc) => bloc.add(const ExchangeRequested()),
      expect: () => [
        const ExchangeLoading(),
        const ExchangeFailure(
          ExchangeMessages.server,
          ExchangeFailureReason.server,
        ),
      ],
    );
  });
}
