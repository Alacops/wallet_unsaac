import 'package:equatable/equatable.dart';

/// Tipo de cambio de referencia entre dos monedas (Reto 1).
///
/// Es la segunda fuente REST del panel: independiente del clima y de Firestore.
class ExchangeRate extends Equatable {
  const ExchangeRate({
    required this.base,
    required this.quote,
    required this.rate,
    required this.date,
  });

  final String base;
  final String quote;
  final double rate;
  final DateTime date;

  @override
  List<Object?> get props => [base, quote, rate, date];
}
