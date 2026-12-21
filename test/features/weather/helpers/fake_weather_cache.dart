import 'package:wallet_unsaac/features/weather/data/cache/weather_cache.dart';
import 'package:wallet_unsaac/features/weather/domain/entities/weather.dart';

/// Caché en memoria para las pruebas del bloc (Reto 2), sin SharedPreferences.
class FakeWeatherCache implements WeatherCache {
  FakeWeatherCache([this._stored]);

  Weather? _stored;

  @override
  Future<Weather?> read() async => _stored;

  @override
  Future<void> write(Weather weather) async => _stored = weather;
}
