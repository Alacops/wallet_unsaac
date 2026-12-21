import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/exchange/domain/entities/exchange_rate.dart';
import 'package:wallet_unsaac/features/exchange/domain/failures/exchange_failure.dart';
import 'package:wallet_unsaac/features/exchange/presentation/blocs/exchange/exchange_bloc.dart';
import 'package:wallet_unsaac/features/exchange/presentation/widgets/exchange_card.dart';

import 'helpers/fake_exchange_repository.dart';

final ExchangeRate _rate = ExchangeRate(
  base: 'USD',
  quote: 'PEN',
  rate: 3.751,
  date: DateTime(2026, 11, 30),
);

Future<void> _pumpCard(WidgetTester tester, FakeExchangeRepository repository) {
  return tester.pumpWidget(
    MaterialApp(
      home: BlocProvider<ExchangeBloc>(
        create: (_) => ExchangeBloc(repository: repository),
        child: const Scaffold(body: ExchangeCard()),
      ),
    ),
  );
}

void main() {
  testWidgets('muestra el tipo de cambio y permite actualizar', (tester) async {
    final repository = FakeExchangeRepository(result: _rate);
    await _pumpCard(tester, repository);

    expect(find.text('Tipo de cambio'), findsOneWidget);
    await tester.tap(find.byKey(const Key('exchange_refresh')));
    await tester.pumpAndSettle();

    expect(find.textContaining('3.751'), findsOneWidget);
  });

  testWidgets('muestra error y reintenta', (tester) async {
    final repository = FakeExchangeRepository(
      error: const ExchangeException(
        ExchangeFailureReason.network,
        ExchangeMessages.network,
      ),
    );
    await _pumpCard(tester, repository);

    await tester.tap(find.byKey(const Key('exchange_refresh')));
    await tester.pumpAndSettle();
    expect(find.text(ExchangeMessages.network), findsOneWidget);

    repository.error = null;
    repository.result = _rate;
    await tester.tap(find.byKey(const Key('exchange_retry')));
    await tester.pumpAndSettle();
    expect(find.textContaining('3.751'), findsOneWidget);
    expect(repository.calls, 2);
  });
}
