import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:wallet_unsaac/features/weather/data/mappers/open_meteo_mapper.dart';
import 'package:wallet_unsaac/features/weather/domain/entities/weather.dart';

/// Guarda y recupera la última respuesta válida del clima (Reto 2).
///
/// Solo se cachea el dato público del clima; nunca una clave ni un token. El
/// bloc usa la caché como respaldo cuando la red falla, para mostrar el último
/// clima con una marca de «desactualizado».
abstract interface class WeatherCache {
  Future<Weather?> read();
  Future<void> write(Weather weather);
}

/// Implementación persistente sobre [SharedPreferences].
class SharedPreferencesWeatherCache implements WeatherCache {
  const SharedPreferencesWeatherCache();

  static const String _key = 'weather_last_response';

  @override
  Future<Weather?> read() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      return Weather(
        city: decoded['city'] as String,
        temperatureC: (decoded['temperatureC'] as num).toDouble(),
        windSpeedKmh: (decoded['windSpeedKmh'] as num).toDouble(),
        weatherCode: (decoded['weatherCode'] as num).toInt(),
        condition: OpenMeteoMapper.describeWeatherCode(
          (decoded['weatherCode'] as num).toInt(),
        ),
        observedAt: DateTime.parse(decoded['observedAt'] as String),
      );
    } on Object {
      // Un formato corrupto se trata como «sin caché», no como error.
      return null;
    }
  }

  @override
  Future<void> write(Weather weather) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = jsonEncode({
      'city': weather.city,
      'temperatureC': weather.temperatureC,
      'windSpeedKmh': weather.windSpeedKmh,
      'weatherCode': weather.weatherCode,
      'observedAt': weather.observedAt.toIso8601String(),
    });
    await prefs.setString(_key, raw);
  }
}
