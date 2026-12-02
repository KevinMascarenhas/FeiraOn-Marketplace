import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../../domain/models/order.dart' as model;
import '../../utils/app_exception.dart';
import '../services/firestore_service.dart';

class OrderRepository {
  OrderRepository(this._firestore);

  final FirestoreService _firestore;

  CollectionReference<Map<String, dynamic>> get _orders =>
      _firestore.collection(FirestorePaths.orders);

  /// Grava todos os pedidos do checkout (um por loja) de forma atômica.
  Future<List<String>> placeOrders(List<model.Order> orders) async {
    try {
      final batch = _firestore.db.batch();
      final ids = <String>[];
      for (final order in orders) {
        final ref = _orders.doc();
        ids.add(ref.id);
        batch.set(ref, {
          ...order.toMap(),
          'status': model.OrderStatus.pending.name,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
      await batch.commit();
      return ids;
    } on FirebaseException {
      throw const AppException(
        'Não foi possível enviar seu pedido. Verifique sua conexão.',
      );
    }
  }

  Stream<List<model.Order>> watchCustomerOrders(String customerId) => _orders
      .where('customerId', isEqualTo: customerId)
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((s) => _firestore.fromQuery(s, model.Order.fromMap));

  Stream<List<model.Order>> watchStoreOrders(String storeId) => _orders
      .where('storeId', isEqualTo: storeId)
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((s) => _firestore.fromQuery(s, model.Order.fromMap));

  /// Lojista avança o pedido; cliente só pode cancelar enquanto `pending`
  /// (a regra fica no `firestore.rules`).
  Future<void> updateStatus(String orderId, model.OrderStatus status) async {
    try {
      await _orders.doc(orderId).update({
        'status': status.name,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseException catch (e) {
      // DIAGNÓSTICO TEMPORÁRIO: mostra o código real do Firebase.
      debugPrint('updateStatus($orderId -> ${status.name}): ${e.code} ${e.message}');
      throw AppException(
        'Não foi possível atualizar o pedido [${e.code}]: ${e.message}',
      );
    }
  }
}
