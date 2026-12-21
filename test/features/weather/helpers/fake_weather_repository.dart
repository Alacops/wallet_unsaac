import 'package:wallet_unsaac/features/weather/domain/entities/weather.dart';
import 'package:wallet_unsaac/features/weather/domain/failures/weather_failure.dart';
import 'package:wallet_unsaac/features/weather/domain/repositories/weather_repository.dart';

/// Doble del repositorio del clima para las pruebas de bloc y widget.
///
/// Devuelve `result` si se le pasó uno; si no, lanza `error`. Cuenta las
/// llamadas para verificar que el reintento vuelva a consultar.
class FakeWeatherRepository implements WeatherRepository {
  FakeWeatherRepository({this.result, this.error});

  Weather? result;
  WeatherException? error;
  int calls = 0;

  @override
  Future<Weather> fetchCurrentWeather() async {
    calls++;
    if (result != null) return result!;
    throw error ??
        const WeatherException(
          WeatherFailureReason.unknown,
          WeatherMessages.unknown,
        );
  }
}
