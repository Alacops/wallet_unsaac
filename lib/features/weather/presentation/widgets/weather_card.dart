import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wallet_unsaac/features/weather/domain/entities/weather.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather/weather_bloc.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather/weather_event.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather/weather_state.dart';

/// Tarjeta del clima de Cusco alimentada por Open-Meteo.
///
/// La consulta se inicia con el botón «Consultar clima» para que la pantalla
/// no dependa de la red al construirse.
class WeatherCard extends StatelessWidget {
  const WeatherCard({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: BlocBuilder<WeatherBloc, WeatherState>(
          builder: (context, state) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: scheme.primaryContainer,
                      child: Icon(
                        Icons.cloud_outlined,
                        color: scheme.onPrimaryContainer,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Clima en Cusco',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            'Open-Meteo · datos en tiempo real',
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
                  WeatherInitial() => _InitialWeather(
                    onFetch: () => context.read<WeatherBloc>().add(
                      const WeatherRequested(),
                    ),
                  ),
                  WeatherLoading() => const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  WeatherReady(:final weather, :final isStale) => _ReadyWeather(
                    weather: weather,
                    isStale: isStale,
                    onRefresh: () => context.read<WeatherBloc>().add(
                      const WeatherRequested(),
                    ),
                  ),
                  WeatherFailure(:final message) => _FailureWeather(
                    message: message,
                    onRetry: () => context.read<WeatherBloc>().add(
                      const WeatherRetryRequested(),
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

class _InitialWeather extends StatelessWidget {
  const _InitialWeather({required this.onFetch});

  final VoidCallback onFetch;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Consulta el clima actual de Cusco.'),
        const SizedBox(height: 10),
        FilledButton.tonalIcon(
          key: const Key('weather_refresh'),
          onPressed: onFetch,
          icon: const Icon(Icons.cloud_sync_outlined),
          label: const Text('Consultar clima'),
        ),
      ],
    );
  }
}

class _ReadyWeather extends StatelessWidget {
  const _ReadyWeather({
    required this.weather,
    required this.isStale,
    required this.onRefresh,
  });

  final Weather weather;
  final bool isStale;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Reto 2: cuando el dato viene de la caché, se marca «desactualizado».
        if (isStale)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _StaleBadge(),
          ),
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${weather.temperatureC.toStringAsFixed(1)} °C',
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${weather.condition} · viento '
                    '${weather.windSpeedKmh.toStringAsFixed(1)} km/h',
                  ),
                ],
              ),
            ),
            IconButton(
              key: const Key('weather_refresh'),
              tooltip: 'Actualizar clima',
              onPressed: onRefresh,
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
        ),
      ],
    );
  }
}

/// Insignia de «desactualizado» para el dato de caché (Reto 2).
class _StaleBadge extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: scheme.tertiaryContainer,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.history_rounded,
              size: 14,
              color: scheme.onTertiaryContainer,
            ),
            const SizedBox(width: 6),
            Text(
              'Desactualizado',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: scheme.onTertiaryContainer,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FailureWeather extends StatelessWidget {
  const _FailureWeather({required this.message, required this.onRetry});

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
            Icon(Icons.cloud_off_rounded, color: scheme.error),
            const SizedBox(width: 8),
            Expanded(child: Text(message)),
          ],
        ),
        const SizedBox(height: 10),
        FilledButton.tonalIcon(
          key: const Key('weather_retry'),
          onPressed: onRetry,
          icon: const Icon(Icons.refresh_rounded),
          label: const Text('Reintentar'),
        ),
      ],
    );
  }
}
