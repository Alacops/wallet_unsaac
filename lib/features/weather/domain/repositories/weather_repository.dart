import 'package:wallet_unsaac/features/weather/domain/entities/weather.dart';

/// Contrato del servicio de clima.
///
/// El dominio no importa `http` ni `dart:convert`. Define qué es un clima, qué
/// puede fallar y qué operación ofrece el repositorio.
abstract interface class WeatherRepository {
  Future<Weather> fetchCurrentWeather();
}
