import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/wallet/data/repositories/in_memory_wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';

Movement _movement({
  required String id,
  required DateTime date,
  double amount = 10,
  MovementType type = MovementType.expense,
}) {
  return Movement(
    id: id,
    title: 'Movimiento $id',
    category: 'Prueba',
    amount: amount,
    type: type,
    date: date,
  );
}

void main() {
  group('InMemoryWalletRepository', () {
    test('watchSummary emite el estado inicial y los cambios', () async {
      final repository = InMemoryWalletRepository(
        latency: Duration.zero,
        movements: <Movement>[],
      );
      addTearDown(repository.dispose);

      final events = <WalletSummary>[];
      final subscription = repository.watchSummary().listen(events.add);

      await Future<void>.delayed(Duration.zero);
      await repository.addMovement(
        _movement(id: 'tx-1', date: DateTime(2026, 11, 2)),
      );
      await Future<void>.delayed(Duration.zero);
      await subscription.cancel();

      expect(events, hasLength(2));
      expect(events.first.movements, isEmpty);
      expect(events.last.movements, hasLength(1));
      expect(events.last.movements.single.id, 'tx-1');
    });

    test(
      'watchMonth solo trae los movimientos del mes pedido (Reto 1)',
      () async {
        final repository = InMemoryWalletRepository(
          latency: Duration.zero,
          movements: <Movement>[
            _movement(id: 'nov-1', date: DateTime(2026, 11, 3)),
            _movement(id: 'nov-2', date: DateTime(2026, 11, 28)),
            _movement(id: 'oct-1', date: DateTime(2026, 10, 30)),
            _movement(id: 'dic-1', date: DateTime(2026, 12, 1)),
          ],
        );
        addTearDown(repository.dispose);

        final summary = await repository.watchMonth(DateTime(2026, 11)).first;

        final ids = summary.movements.map((movement) => movement.id).toList();
        expect(ids, containsAll(<String>['nov-1', 'nov-2']));
        expect(ids, isNot(contains('oct-1')));
        expect(ids, isNot(contains('dic-1')));
      },
    );

    test(
      'softDelete oculta el movimiento pero conserva el documento (Reto 2)',
      () async {
        final repository = InMemoryWalletRepository(
          latency: Duration.zero,
          movements: <Movement>[
            _movement(id: 'tx-1', date: DateTime(2026, 11, 2)),
            _movement(id: 'tx-2', date: DateTime(2026, 11, 3)),
          ],
        );
        addTearDown(repository.dispose);

        final before = await repository.loadSummary();
        expect(before.movements, hasLength(2));

        final after = await repository.softDelete('tx-1');

        expect(after.movements, hasLength(1));
        expect(after.movements.single.id, 'tx-2');
        // El id no se pierde: un borrado lógico repetido es idempotente y la
        // papelera se puede reconstruir desde el documento conservado.
        final again = await repository.softDelete('tx-1');
        expect(again.movements, hasLength(1));
      },
    );
  });
}
