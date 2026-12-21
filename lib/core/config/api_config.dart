/// Configuración de servicios externos leída en tiempo de compilación.
///
/// Los valores se inyectan con `--dart-define`; nunca se escriben en el
/// repositorio. Open-Meteo no requiere clave, pero el mecanismo queda listo
/// para un servicio que sí la necesite (Reto 3). Las coordenadas y el nombre de
/// Cusco viven aquí, no dispersos en la UI.
abstract final class ApiConfig {
  static const String openMeteoBaseUrl = String.fromEnvironment(
    'OPEN_METEO_BASE_URL',
    defaultValue: 'https://api.open-meteo.com',
  );

  static const String openMeteoApiKey = String.fromEnvironment(
    'OPEN_METEO_API_KEY',
    defaultValue: '',
  );

  /// Reto 1 · segunda fuente REST (tipo de cambio). open.er-api.com es el
  /// acceso abierto de ExchangeRate-API: público, sin clave y con PEN incluido.
  static const String exchangeBaseUrl = String.fromEnvironment(
    'EXCHANGE_BASE_URL',
    defaultValue: 'https://open.er-api.com',
  );

  static const double cuscoLatitude = -13.5318;
  static const double cuscoLongitude = -71.9675;
  static const String cuscoName = 'Cusco';
}
