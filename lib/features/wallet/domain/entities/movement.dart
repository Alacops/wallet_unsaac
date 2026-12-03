import 'package:equatable/equatable.dart';

/// Tipo de movimiento financiero.
enum MovementType { income, expense }

/// Movimiento financiero del dominio. No conoce Flutter ni Firebase.
///
/// `amount` siempre es positivo; el signo se deriva del [type]. Esto evita
/// inconsistencias al sumar y simplifica el cálculo del saldo.
///
/// Implementa [Equatable] porque viaja dentro del estado del bloc. Dos
/// movimientos con los mismos valores deben compararse como iguales para que
/// el estado pueda compararse por valor y el bloc no emita de más.
class Movement extends Equatable {
  const Movement({
    required this.id,
    required this.title,
    required this.category,
    required this.amount,
    required this.type,
    required this.date,
    this.deletedAt,
    this.createdAt,
    this.updatedAt,
    this.createdBy,
  });

  final String id;
  final String title;
  final String category;
  final double amount;
  final MovementType type;
  final DateTime date;

  /// Marca de borrado lógico (Sesión 5 · Reto 2). Si es `null` el movimiento
  /// está activo; si tiene fecha, vive en la papelera y no aparece en la lista,
  /// pero el documento se conserva y el [id] no se pierde.
  final DateTime? deletedAt;

  /// Campos de auditoría (Sesión 5 · Reto 3). Los escribe el servidor con
  /// `serverTimestamp()` y el `uid` del autor; el cliente no los puede
  /// falsificar porque las reglas los protegen. El dominio los expone como
  /// metadatos opcionales: una entidad recién creada en la interfaz todavía no
  /// los tiene.
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final String? createdBy;

  bool get isIncome => type == MovementType.income;

  bool get isActive => deletedAt == null;

  double get signedAmount => isIncome ? amount : -amount;

  /// Devuelve una copia del movimiento con los campos indicados cambiados.
  /// El [id] no se puede cambiar: si cambiara, el movimiento se convertiría
  /// en otro y la eliminación posterior fallaría.
  Movement copyWith({
    String? title,
    String? category,
    double? amount,
    MovementType? type,
    DateTime? date,
    DateTime? deletedAt,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? createdBy,
  }) {
    return Movement(
      id: id,
      title: title ?? this.title,
      category: category ?? this.category,
      amount: amount ?? this.amount,
      type: type ?? this.type,
      date: date ?? this.date,
      deletedAt: deletedAt ?? this.deletedAt,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      createdBy: createdBy ?? this.createdBy,
    );
  }

  @override
  List<Object?> get props => [
    id,
    title,
    category,
    amount,
    type,
    date,
    deletedAt,
    createdAt,
    updatedAt,
    createdBy,
  ];
}
