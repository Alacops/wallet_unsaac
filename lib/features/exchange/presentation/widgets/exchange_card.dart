import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wallet_unsaac/features/exchange/domain/entities/exchange_rate.dart';
import 'package:wallet_unsaac/features/exchange/presentation/blocs/exchange/exchange_bloc.dart';
import 'package:wallet_unsaac/features/exchange/presentation/blocs/exchange/exchange_event.dart';
import 'package:wallet_unsaac/features/exchange/presentation/blocs/exchange/exchange_state.dart';

/// Tarjeta del tipo de cambio USD→PEN (Reto 1 · segunda fuente REST).
///
/// Es independiente del clima y de Firestore: si una fuente falla, las demás
/// siguen funcionando.
class ExchangeCard extends StatelessWidget {
  const ExchangeCard({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: BlocBuilder<ExchangeBloc, ExchangeState>(
          builder: (context, state) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: scheme.secondaryContainer,
                      child: Icon(
                        Icons.currency_exchange_rounded,
                        color: scheme.onSecondaryContainer,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Tipo de cambio',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            'open.er-api.com · tasa diaria',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                switch (state) {
                  ExchangeInitial() => _InitialExchange(
                    onFetch: () => context.read<ExchangeBloc>().add(
                      const ExchangeRequested(),
                    ),
                  ),
                  ExchangeLoading() => const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  ExchangeReady(:final rate) => _ReadyExchange(
                    rate: rate,
                    onRefresh: () => context.read<ExchangeBloc>().add(
                      const ExchangeRequested(),
                    ),
                  ),
                  ExchangeFailure(:final message) => _FailureExchange(
                    message: message,
                    onRetry: () => context.read<ExchangeBloc>().add(
                      const ExchangeRetryRequested(),
                    ),
                  ),
                },
              ],
            );
          },
        ),
      ),
    );
  }
}

class _InitialExchange extends StatelessWidget {
  const _InitialExchange({required this.onFetch});

  final VoidCallback onFetch;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Consulta cuántos soles vale un dólar.'),
        const SizedBox(height: 10),
        FilledButton.tonalIcon(
          key: const Key('exchange_refresh'),
          onPressed: onFetch,
          icon: const Icon(Icons.sync_rounded),
          label: const Text('Consultar cambio'),
        ),
      ],
    );
  }
}

class _ReadyExchange extends StatelessWidget {
  const _ReadyExchange({required this.rate, required this.onRefresh});

  final ExchangeRate rate;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '1 ${rate.base} = ${rate.rate.toStringAsFixed(3)} ${rate.quote}',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Actualizado el ${rate.date.day}/${rate.date.month}/${rate.date.year}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        IconButton(
          key: const Key('exchange_refresh'),
          tooltip: 'Actualizar cambio',
          onPressed: onRefresh,
          icon: const Icon(Icons.refresh_rounded),
        ),
      ],
    );
  }
}

class _FailureExchange extends StatelessWidget {
  const _FailureExchange({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.sync_problem_rounded, color: scheme.error),
            const SizedBox(width: 8),
            Expanded(child: Text(message)),
          ],
        ),
        const SizedBox(height: 10),
        FilledButton.tonalIcon(
          key: const Key('exchange_retry'),
          onPressed: onRetry,
          icon: const Icon(Icons.refresh_rounded),
          label: const Text('Reintentar'),
        ),
      ],
    );
  }
}
