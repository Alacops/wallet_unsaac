import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';

/// Traduce entre la entidad de dominio y el documento de Firestore.
///
/// Toda la dependencia de `cloud_firestore` en la escritura y lectura de
/// movimientos vive aquí: el dominio y la presentación nunca importan Firestore.
/// Convierte `DateTime` ↔ `Timestamp`, tolera campos faltantes y conoce el
/// `id` como identificador del documento, no como un campo guardado.
abstract final class MovementFirestoreMapper {
  /// Escribe los cinco campos del modelo con el tipo correcto. Los campos de
  /// borrado lógico y auditoría (Retos 2 y 3) solo se incluyen si existen, para
  /// no guardar claves nulas; el servidor los sobrescribe con `serverTimestamp`.
  static Map<String, Object?> toMap(Movement movement) {
    return {
      'title': movement.title,
      'category': movement.category,
      'amount': movement.amount,
      'type': movement.type.name,
      'date': Timestamp.fromDate(movement.date),
      if (movement.deletedAt != null)
        'deletedAt': Timestamp.fromDate(movement.deletedAt!),
      if (movement.createdAt != null)
        'createdAt': Timestamp.fromDate(movement.createdAt!),
      if (movement.updatedAt != null)
        'updatedAt': Timestamp.fromDate(movement.updatedAt!),
      if (movement.createdBy != null) 'createdBy': movement.createdBy,
    };
  }

  /// Reconstruye el movimiento desde el [id] del documento y sus datos. Tolera
  /// campos faltantes con valores seguros y acepta la fecha como `Timestamp` o
  /// como cadena ISO por compatibilidad.
  static Movement fromMap(String id, Map<String, dynamic> data) {
    return Movement(
      id: id,
      title: (data['title'] as String?)?.trim().isNotEmpty == true
          ? (data['title'] as String).trim()
          : 'Sin título',
      category: (data['category'] as String?) ?? 'Sin categoría',
      amount: (data['amount'] as num?)?.toDouble() ?? 0,
      type: data['type'] == MovementType.income.name
          ? MovementType.income
          : MovementType.expense,
      date: _readDate(data['date']),
      deletedAt: _readOptionalDate(data['deletedAt']),
      createdAt: _readOptionalDate(data['createdAt']),
      updatedAt: _readOptionalDate(data['updatedAt']),
      createdBy: data['createdBy'] as String?,
    );
  }

  /// Variante que recibe un documento de Firestore y delega en [fromMap].
  static Movement fromSnapshot(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    final data = snapshot.data();
    if (data == null) {
      throw StateError('El documento ${snapshot.id} no tiene datos.');
    }
    return fromMap(snapshot.id, data);
  }

  static DateTime _readDate(Object? raw) {
    if (raw is Timestamp) return raw.toDate();
    if (raw is String) return DateTime.parse(raw);
    return DateTime.fromMillisecondsSinceEpoch(0);
  }

  static DateTime? _readOptionalDate(Object? raw) {
    if (raw is Timestamp) return raw.toDate();
    if (raw is String) return DateTime.tryParse(raw);
    return null;
  }
}
