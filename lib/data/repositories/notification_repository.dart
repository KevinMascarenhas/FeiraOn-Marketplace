import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/models/app_notification.dart';
import '../../utils/app_exception.dart';
import '../services/firestore_service.dart';

/// Avisos dentro do app (`users/{uid}/notifications`).
class NotificationRepository {
  NotificationRepository(this._firestore);

  final FirestoreService _firestore;

  CollectionReference<Map<String, dynamic>> _notifications(String uid) =>
      _firestore.collection(FirestorePaths.notifications(uid));

  /// Os 50 avisos mais recentes do usuário.
  Stream<List<AppNotification>> watch(String uid) => _notifications(uid)
      .orderBy('createdAt', descending: true)
      .limit(50)
      .snapshots()
      .map((s) => _firestore.fromQuery(s, AppNotification.fromMap));

  /// Envia um aviso para outro usuário.
  ///
  /// É chamado depois que o pedido já foi gravado e nunca lança erro: se o
  /// aviso falhar (sem conexão, regras desatualizadas), o pedido continua
  /// valendo.
  Future<void> send(String userId, AppNotification notification) async {
    if (userId.isEmpty) return;
    try {
      await _notifications(userId).add({
        ...notification.toMap(),
        'createdAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseException {
      // O aviso é um extra; o pedido já foi salvo.
    }
  }

  /// Marca os avisos como lidos.
  Future<void> markRead(String uid, Iterable<String> ids) async {
    if (ids.isEmpty) return;
    try {
      final batch = _firestore.db.batch();
      for (final id in ids) {
        batch.update(_notifications(uid).doc(id), {'read': true});
      }
      await batch.commit();
    } on FirebaseException {
      throw const AppException(
        'Não foi possível atualizar as notificações. Verifique sua conexão.',
      );
    }
  }
}
