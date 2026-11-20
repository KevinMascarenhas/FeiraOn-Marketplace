import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/models/review.dart';
import '../../utils/app_exception.dart';
import '../services/firestore_service.dart';

/// Avaliações das lojas (`stores/{storeId}/reviews/{orderId}`).
class ReviewRepository {
  ReviewRepository(this._firestore);

  final FirestoreService _firestore;

  Stream<List<Review>> watchByStore(String storeId, {int limit = 50}) =>
      _firestore
          .collection(FirestorePaths.reviews(storeId))
          .orderBy('createdAt', descending: true)
          .limit(limit)
          .snapshots()
          .map((s) => _firestore.fromQuery(s, Review.fromMap));

  /// Ids dos pedidos que o cliente já avaliou nesta loja.
  Future<bool> exists(String storeId, String orderId) async {
    final doc = await _firestore
        .collection(FirestorePaths.reviews(storeId))
        .doc(orderId)
        .get();
    return doc.exists;
  }

  /// Grava a avaliação e soma a nota no resumo da loja (`ratingSum`,
  /// `ratingCount`) na mesma gravação. As regras conferem que a soma bate
  /// com a avaliação criada e que o pedido foi entregue a quem avaliou.
  Future<void> submit({
    required String storeId,
    required Review review,
  }) async {
    if (review.rating < 1 || review.rating > 5) {
      throw const AppException('Escolha de 1 a 5 estrelas.');
    }
    try {
      final batch = _firestore.db.batch();
      batch.set(
        _firestore.collection(FirestorePaths.reviews(storeId)).doc(
          review.orderId,
        ),
        {...review.toMap(), 'createdAt': FieldValue.serverTimestamp()},
      );
      batch.update(
        _firestore.collection(FirestorePaths.stores).doc(storeId),
        {
          'ratingSum': FieldValue.increment(review.rating),
          'ratingCount': FieldValue.increment(1),
          'lastReviewId': review.orderId,
        },
      );
      await batch.commit();
    } on FirebaseException catch (e) {
      throw AppException(
        e.code == 'permission-denied'
            ? 'Este pedido já foi avaliado ou ainda não foi entregue.'
            : 'Não foi possível enviar sua avaliação. Tente novamente.',
      );
    }
  }
}
