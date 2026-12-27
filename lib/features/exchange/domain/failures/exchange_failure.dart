/// Motivos por los que la consulta del tipo de cambio puede fallar (Reto 1).
///
/// Se mantiene separada de la del clima: cada fuente tiene su propio contrato,
/// como muestra la figura de capas de la guía. La taxonomía es la misma porque
/// ambas consumen una API REST.
enum ExchangeFailureReason {
  network,
  timeout,
  notFound,
  server,
  invalidResponse,
  unknown,
}

class ExchangeException implements Exception {
  const ExchangeException(this.reason, this.message);

  final ExchangeFailureReason reason;
  final String message;

  @override
  String toString() => 'ExchangeException(${reason.name}): $message';
}

abstract final class ExchangeMessages {
  static const String network =
      'Sin conexión. Revisa tu red e inténtalo de nuevo.';
  static const String timeout =
      'El servicio tardó demasiado. Inténtalo de nuevo.';
  static const String notFound = 'No se encontró el tipo de cambio solicitado.';
  static const String server =
      'El servicio de cambio no está disponible ahora.';
  static const String invalidResponse =
      'La respuesta del servicio no tiene el formato esperado.';
  static const String unknown = 'Ocurrió un error inesperado.';

  static String forReason(ExchangeFailureReason reason) => switch (reason) {
    ExchangeFailureReason.network => network,
    ExchangeFailureReason.timeout => timeout,
    ExchangeFailureReason.notFound => notFound,
    ExchangeFailureReason.server => server,
    ExchangeFailureReason.invalidResponse => invalidResponse,
    ExchangeFailureReason.unknown => unknown,
  };
}
