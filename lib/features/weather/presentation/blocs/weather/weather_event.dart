import 'package:equatable/equatable.dart';

/// Eventos del clima. La pantalla no habla con el repositorio: envía eventos.
sealed class WeatherEvent extends Equatable {
  const WeatherEvent();
  @override
  List<Object?> get props => const [];
}

/// Primera consulta, disparada por el botón «Consultar clima».
final class WeatherRequested extends WeatherEvent {
  const WeatherRequested();
}

/// Reintento manual tras un error. Comparte el manejador con [WeatherRequested].
final class WeatherRetryRequested extends WeatherEvent {
  const WeatherRetryRequested();
}
