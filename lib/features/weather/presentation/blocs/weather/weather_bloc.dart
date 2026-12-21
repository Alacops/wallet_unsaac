// ignore_for_file: prefer_initializing_formals
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wallet_unsaac/features/weather/data/cache/weather_cache.dart';
import 'package:wallet_unsaac/features/weather/domain/failures/weather_failure.dart';
import 'package:wallet_unsaac/features/weather/domain/repositories/weather_repository.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather/weather_event.dart';
import 'package:wallet_unsaac/features/weather/presentation/blocs/weather/weather_state.dart';

/// Bloc que gobierna la consulta del clima externo.
///
/// Emite `Loading`, llama al repositorio y emite `Ready` o `Failure`. No conoce
/// HTTP ni JSON. Si se le pasa una [WeatherCache] (Reto 2), guarda cada éxito y,
/// cuando la red falla, muestra el último dato marcado como «desactualizado».
class WeatherBloc extends Bloc<WeatherEvent, WeatherState> {
  WeatherBloc({required WeatherRepository repository, WeatherCache? cache})
    : _repository = repository,
      _cache = cache,
      super(const WeatherInitial()) {
    on<WeatherRequested>(_onRequested);
    on<WeatherRetryRequested>(_onRequested);
  }

  final WeatherRepository _repository;
  final WeatherCache? _cache;

  Future<void> _onRequested(
    WeatherEvent event,
    Emitter<WeatherState> emit,
  ) async {
    if (state is WeatherLoading) return;
    emit(const WeatherLoading());
    try {
      final weather = await _repository.fetchCurrentWeather();
      if (emit.isDone) return;
      await _cache?.write(weather);
      emit(WeatherReady(weather));
    } on WeatherException catch (error) {
      if (emit.isDone) return;
      // Reto 2: ante un fallo, intenta el último dato cacheado.
      final cached = await _cache?.read();
      if (emit.isDone) return;
      if (cached != null) {
        emit(WeatherReady(cached, isStale: true));
      } else {
        emit(WeatherFailure(error.message, error.reason));
      }
    } on Exception {
      if (emit.isDone) return;
      emit(
        const WeatherFailure(
          WeatherMessages.unknown,
          WeatherFailureReason.unknown,
        ),
      );
    }
  }
}
