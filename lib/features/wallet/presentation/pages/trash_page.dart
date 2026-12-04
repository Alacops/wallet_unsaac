import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wallet_unsaac/core/utils/money.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_bloc.dart';
import 'package:wallet_unsaac/features/wallet/presentation/blocs/movements/movements_event.dart';

/// Pantalla de papelera (Sesión 6 · Reto 3).
///
/// Lista los movimientos con borrado lógico (`deletedAt`) que el repositorio
/// conserva, y permite restaurarlos. La lectura es puntual (`loadTrash`): se
/// vuelve a pedir al entrar y después de cada restauración. La acción de
/// restaurar pasa por el [MovementsBloc], de modo que la lista activa del home
/// se actualiza sola por el stream de `watchSummary()`.
class TrashPage extends StatefulWidget {
  const TrashPage({super.key});

  @override
  State<TrashPage> createState() => _TrashPageState();
}

class _TrashPageState extends State<TrashPage> {
  late Future<List<Movement>> _trash;

  @override
  void initState() {
    super.initState();
    _trash = context.read<WalletRepository>().loadTrash();
  }

  void _reload() {
    setState(() {
      _trash = context.read<WalletRepository>().loadTrash();
    });
  }

  Future<void> _restore(Movement movement) async {
    context.read<MovementsBloc>().add(MovementRestored(movement.id));
    final messenger = ScaffoldMessenger.of(context);
    // La escritura es asíncrona; se espera un instante para que `loadTrash`
    // refleje la papelera ya sin el movimiento restaurado.
    await Future<void>.delayed(const Duration(milliseconds: 400));
    if (!mounted) return;
    _reload();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text('Se restauró «${movement.title}».')),
      );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Papelera')),
      body: FutureBuilder<List<Movement>>(
        future: _trash,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final trash = snapshot.data ?? const <Movement>[];
          if (trash.isEmpty) {
            return const _EmptyTrash();
          }
          return ListView.builder(
            key: const Key('trash_list'),
            padding: const EdgeInsets.all(16),
            itemCount: trash.length,
            itemBuilder: (context, index) {
              final movement = trash[index];
              return Padding(
                key: ValueKey('trash_${movement.id}'),
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(
                  child: ListTile(
                    leading: const Icon(Icons.delete_outline_rounded),
                    title: Text(
                      movement.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text(
                      '${movement.category} · '
                      '${movement.isIncome ? '+' : '-'} '
                      '${MoneyFormat.soles(movement.amount)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: TextButton.icon(
                      onPressed: () => _restore(movement),
                      icon: const Icon(Icons.restore_rounded),
                      label: const Text('Restaurar'),
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _EmptyTrash extends StatelessWidget {
  const _EmptyTrash();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.delete_outline_rounded, size: 56, color: scheme.primary),
            const SizedBox(height: 16),
            const Text('La papelera está vacía.', textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text(
              'Los movimientos que envíes a la papelera aparecerán aquí y '
              'podrás restaurarlos.',
              textAlign: TextAlign.center,
              style: TextStyle(color: scheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}
