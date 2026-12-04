import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';

/// Contrato de la capa de datos.
///
/// La presentación y el dominio dependen de esta abstracción, nunca de una
/// implementación concreta. En la Sesión 2 la implementación sigue siendo en
/// memoria; en la Sesión 5 se sustituirá por Firestore sin tocar la interfaz.
///
/// Cada operación devuelve el resumen actualizado. Esa decisión mantiene el
/// bloc libre de cálculos y permite probar el repositorio por separado.
///
/// La Sesión 5 sustituye la implementación en memoria por una sobre Cloud
/// Firestore sin tocar esta interfaz y añade la lectura reactiva
/// ([watchSummary]) que `snapshots()` hace posible. El bloc sigue siendo el
/// dueño del estado a través de [loadSummary]; la integración plena del CRUD
/// reactivo corresponde a la Sesión 6.
abstract interface class WalletRepository {
  /// Lee el resumen completo de la billetera (lectura puntual).
  Future<WalletSummary> loadSummary();

  /// Observa el resumen y recibe una nueva emisión después de cada cambio.
  ///
  /// Es la operación reactiva: sobre Firestore se apoya en `snapshots()`; en
  /// memoria, en un `StreamController.broadcast`. Solo expone los movimientos
  /// activos (Reto 2: los borrados lógicamente quedan fuera).
  Stream<WalletSummary> watchSummary();

  /// Observa solo los movimientos del mes indicado, ordenados por fecha
  /// descendente (Sesión 5 · Reto 1). El filtro por rango vive en la consulta;
  /// no trae documentos de otro mes.
  Stream<WalletSummary> watchMonth(DateTime month);

  /// Registra un movimiento y devuelve el resumen resultante.
  Future<WalletSummary> addMovement(Movement movement);

  /// Reemplaza un movimiento existente por su versión editada, sin cambiar su
  /// posición, y devuelve el resumen resultante (Reto 1). Si el identificador
  /// no existe, la operación no falla: es idempotente.
  Future<WalletSummary> updateMovement(Movement movement);

  /// Elimina el movimiento indicado y devuelve el resumen resultante.
  ///
  /// Si el identificador no existe, la operación no falla: es idempotente.
  Future<WalletSummary> removeMovement(String movementId);

  /// Borrado lógico (Sesión 5 · Reto 2): marca el movimiento con `deletedAt`
  /// en vez de borrarlo. Desaparece de la lista pero el documento se conserva
  /// y el [id] no se pierde, de modo que la papelera se puede reconstruir.
  Future<WalletSummary> softDelete(String movementId);

  /// Restaura un movimiento de la papelera (Sesión 6 · Reto 3): borra la marca
  /// `deletedAt`, de modo que vuelve a la lista activa sin perder su [id] ni su
  /// historial. Devuelve el resumen resultante; es idempotente.
  Future<WalletSummary> restore(String movementId);

  /// Lee los movimientos que viven en la papelera (Sesión 6 · Reto 3): los que
  /// tienen `deletedAt`. Es una lectura puntual: la pantalla de papelera la
  /// vuelve a pedir después de restaurar.
  Future<List<Movement>> loadTrash();

  /// Vacía el historial y devuelve el resumen resultante.
  Future<WalletSummary> clearMovements();
}
