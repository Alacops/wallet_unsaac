import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:wallet_unsaac/core/config/api_config.dart';
import 'package:wallet_unsaac/features/exchange/data/mappers/er_api_mapper.dart';
import 'package:wallet_unsaac/features/exchange/domain/entities/exchange_rate.dart';
import 'package:wallet_unsaac/features/exchange/domain/failures/exchange_failure.dart';
import 'package:wallet_unsaac/features/exchange/domain/repositories/exchange_repository.dart';

/// Cliente REST de open.er-api.com para el tipo de cambio USD→PEN (Reto 1).
///
/// Comparte el patrón del repositorio del clima: timeout, un reintento para
/// fallos transitorios y traducción de errores a `ExchangeException`.
class ErApiExchangeRepository implements ExchangeRepository {
  ErApiExchangeRepository({
    http.Client? client,
    Uri? endpoint,
    this.timeout = const Duration(seconds: 8),
    this.maxRetries = 1,
    this.retryDelay = const Duration(milliseconds: 400),
  }) : _client = client ?? http.Client(),
       _endpoint = endpoint ?? _defaultEndpoint();

  final http.Client _client;
  final Uri _endpoint;
  final Duration timeout;
  final int maxRetries;
  final Duration retryDelay;

  static Uri _defaultEndpoint() {
    final base = Uri.parse(ApiConfig.exchangeBaseUrl);
    return base.replace(path: '${base.path}/v6/latest/USD');
  }

  @override
  Future<ExchangeRate> fetchUsdToPen() async {
    Object? lastError;
    for (var attempt = 0; attempt <= maxRetries; attempt++) {
      try {
        return await _fetchOnce();
      } on ExchangeException catch (error) {
        lastError = error;
        final retriable =
            error.reason == ExchangeFailureReason.network ||
            error.reason == ExchangeFailureReason.timeout ||
            error.reason == ExchangeFailureReason.server;
        if (!retriable || attempt == maxRetries) rethrow;
        if (retryDelay > Duration.zero) await Future<void>.delayed(retryDelay);
      }
    }
    throw lastError!;
  }

  Future<ExchangeRate> _fetchOnce() async {
    try {
      final response = await _client
          .get(_endpoint, headers: {'Accept': 'application/json'})
          .timeout(timeout);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw _statusError(response.statusCode);
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw const ExchangeException(
          ExchangeFailureReason.invalidResponse,
          ExchangeMessages.invalidResponse,
        );
      }
      return ErApiMapper.fromJson(decoded);
    } on ExchangeException {
      rethrow;
    } on TimeoutException {
      throw const ExchangeException(
        ExchangeFailureReason.timeout,
        ExchangeMessages.timeout,
      );
    } on SocketException {
      throw const ExchangeException(
        ExchangeFailureReason.network,
        ExchangeMessages.network,
      );
    } on http.ClientException {
      throw const ExchangeException(
        ExchangeFailureReason.network,
        ExchangeMessages.network,
      );
    } on FormatException {
      throw const ExchangeException(
        ExchangeFailureReason.invalidResponse,
        ExchangeMessages.invalidResponse,
      );
    }
  }

  ExchangeException _statusError(int status) {
    if (status == 404) {
      return const ExchangeException(
        ExchangeFailureReason.notFound,
        ExchangeMessages.notFound,
      );
    }
    if (status >= 500) {
      return const ExchangeException(
        ExchangeFailureReason.server,
        ExchangeMessages.server,
      );
    }
    return ExchangeException(
      ExchangeFailureReason.unknown,
      '${ExchangeMessages.unknown} (HTTP $status)',
    );
  }
}
