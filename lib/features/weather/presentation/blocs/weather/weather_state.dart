import 'package:equatable/equatable.dart';
import 'package:wallet_unsaac/features/weather/domain/entities/weather.dart';
import 'package:wallet_unsaac/features/weather/domain/failures/weather_failure.dart';

/// Estados del clima: inicial, cargando, listo y error.
sealed class WeatherState extends Equatable {
  const WeatherState();
  @override
  List<Object?> get props => const [];
}

final class WeatherInitial extends WeatherState {
  const WeatherInitial();
}

final class WeatherLoading extends WeatherState {
  const WeatherLoading();
}

/// Clima disponible. `isStale` indica que el dato viene de la caché porque la
/// red falló (Reto 2): la tarjeta lo marca como «desactualizado».
final class WeatherReady extends WeatherState {
  const WeatherReady(this.weather, {this.isStale = false});

  final Weather weather;
  final bool isStale;

  @override
  List<Object?> get props => [weather, isStale];
}

final class WeatherFailure extends WeatherState {
  const WeatherFailure(this.message, this.reason);

  final String message;
  final WeatherFailureReason reason;

  @override
  List<Object?> get props => [message, reason];
}
