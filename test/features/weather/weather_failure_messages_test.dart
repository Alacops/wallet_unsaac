import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_unsaac/features/weather/domain/failures/weather_failure.dart';

/// Sesión 9 · Casos límite de los mensajes de error del clima.
///
/// La interfaz nunca muestra el código crudo del servicio: cada motivo tiene un
/// mensaje estable. Se comprueba que ninguno queda vacío y que el motivo de red
/// conserva su texto específico.
void main() {
  test('todos los motivos tienen un mensaje no vacío', () {
    for (final reason in WeatherFailureReason.values) {
      expect(WeatherMessages.forReason(reason).trim(), isNotEmpty);
    }
  });

  test('el motivo de red conserva su mensaje', () {
    expect(
      WeatherMessages.forReason(WeatherFailureReason.network),
      WeatherMessages.network,
    );
  });
}
