import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:wallet_unsaac/features/wallet/data/mappers/movement_firestore_mapper.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/movement.dart';
import 'package:wallet_unsaac/features/wallet/domain/entities/wallet_summary.dart';
import 'package:wallet_unsaac/features/wallet/domain/repositories/wallet_repository.dart';

/// Repositorio de movimientos sobre Cloud Firestore.
///
/// La ruta es `users/{uid}/transactions/{txId}`. El `uid` se obtiene del
/// usuario autenticado, nunca de un parámetro que la interfaz pueda falsificar,
/// y las reglas de seguridad lo vuelven a comprobar en el servidor. La lectura
/// reactiva se apoya en `snapshots()`; el orden es por fecha descendente.
class FirestoreWalletRepository implements WalletRepository {
  FirestoreWalletRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
    this.waitForSession = true,
  }) : _firestore = firestore ?? FirebaseFirestore.instance,
       _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  /// Si es `true`, las operaciones esperan a que exista una sesión. La app crea
  /// el repositorio antes de que Firebase Auth termine de restaurar al usuario;
  /// esperar evita leer con un `uid` nulo.
  final bool waitForSession;

  Future<String> _uid() async {
    final current = _auth.currentUser;
    if (current != null) return current.uid;
    if (!waitForSession) {
      throw StateError('No hay una sesión activa para leer Firestore.');
    }
    final user = await _auth.authStateChanges().firstWhere(
      (candidate) => candidate != null,
    );
    return user!.uid;
  }

  CollectionReference<Map<String, dynamic>> _transactions(String uid) {
    return _firestore.collection('users').doc(uid).collection('transactions');
  }

  Query<Map<String, dynamic>> _ordered(String uid) {
    return _transactions(uid).orderBy('date', descending: true);
  }

  /// Convierte el resultado de una consulta en un resumen, descartando los
  /// movimientos con borrado lógico (Reto 2). El filtro es del lado del cliente
  /// porque un documento antiguo puede no tener el campo `deletedAt`, y en
  /// Firestore `isEqualTo: null` no incluye los documentos sin el campo.
  WalletSummary _summary(QuerySnapshot<Map<String, dynamic>> snapshot) {
    final movements = snapshot.docs
        .map(MovementFirestoreMapper.fromSnapshot)
        .where((movement) => movement.isActive)
        .toList(growable: false);
    return WalletSummary(movements: movements);
  }

  @override
  Future<WalletSummary> loadSummary() async {
    final uid = await _uid();
    final snapshot = await _ordered(uid).get();
    return _summary(snapshot);
  }

  @override
  Stream<WalletSummary> watchSummary() async* {
    final uid = await _uid();
    yield* _ordered(uid).snapshots().map(_summary);
  }

  @override
  Stream<WalletSummary> watchMonth(DateTime month) async* {
    final uid = await _uid();
    final start = DateTime(month.year, month.month);
    final end = DateTime(month.year, month.month + 1);
    yield* _transactions(uid)
        .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('date', isLessThan: Timestamp.fromDate(end))
        .orderBy('date', descending: true)
        .snapshots()
        .map(_summary);
  }

  @override
  Future<WalletSummary> addMovement(Movement movement) async {
    final uid = await _uid();
    final data = MovementFirestoreMapper.toMap(movement)
      ..['createdBy'] = uid
      ..['createdAt'] = FieldValue.serverTimestamp()
      ..['updatedAt'] = FieldValue.serverTimestamp();
    await _transactions(uid).doc(movement.id).set(data);
    return loadSummary();
  }

  @override
  Future<WalletSummary> updateMovement(Movement movement) async {
    final uid = await _uid();
    // `createdAt` y `createdBy` no se tocan al editar: las reglas rechazan que
    // cambien. Solo se refresca `updatedAt` (Reto 3).
    final data = MovementFirestoreMapper.toMap(movement)
      ..remove('createdAt')
      ..remove('createdBy')
      ..['updatedAt'] = FieldValue.serverTimestamp();
    await _transactions(uid)
        .doc(movement.id)
        .set(data, SetOptions(merge: true));
    return loadSummary();
  }

  @override
  Future<WalletSummary> removeMovement(String movementId) async {
    final uid = await _uid();
    await _transactions(uid).doc(movementId).delete();
    return loadSummary();
  }

  @override
  Future<WalletSummary> softDelete(String movementId) async {
    final uid = await _uid();
    await _transactions(uid).doc(movementId).set(<String, Object?>{
      'deletedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    return loadSummary();
  }

  @override
  Future<WalletSummary> restore(String movementId) async {
    final uid = await _uid();
    // Reto 3: borra la marca `deletedAt` con `FieldValue.delete()`; el
    // movimiento vuelve a la lista activa sin tocar el resto del documento.
    await _transactions(uid).doc(movementId).set(<String, Object?>{
      'deletedAt': FieldValue.delete(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    return loadSummary();
  }

  @override
  Future<List<Movement>> loadTrash() async {
    final uid = await _uid();
    final snapshot = await _ordered(uid).get();
    return snapshot.docs
        .map(MovementFirestoreMapper.fromSnapshot)
        .where((movement) => !movement.isActive)
        .toList(growable: false);
  }

  @override
  Future<WalletSummary> clearMovements() async {
    final uid = await _uid();
    final snapshot = await _transactions(uid).get();
    final batch = _firestore.batch();
    for (final document in snapshot.docs) {
      batch.delete(document.reference);
    }
    await batch.commit();
    return loadSummary();
  }
}
