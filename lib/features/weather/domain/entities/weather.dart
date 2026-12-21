import 'package:equatable/equatable.dart';

/// Clima actual de una ciudad, ya normalizado para el dominio.
///
/// No sabe de HTTP ni de JSON: es lo que la UI necesita para pintar la tarjeta.
class Weather extends Equatable {
  const Weather({
    required this.city,
    required this.temperatureC,
    required this.windSpeedKmh,
    required this.weatherCode,
    required this.condition,
    required this.observedAt,
  });

  final String city;
  final double temperatureC;
  final double windSpeedKmh;
  final int weatherCode;
  final String condition;
  final DateTime observedAt;

  @override
  List<Object?> get props => [
    city,
    temperatureC,
    windSpeedKmh,
    weatherCode,
    condition,
    observedAt,
  ];
}
