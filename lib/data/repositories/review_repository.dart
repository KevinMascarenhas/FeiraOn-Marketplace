import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/models/review.dart';
import '../../utils/app_exception.dart';
import '../services/firestore_service.dart';

/// Avaliações de lojas (`stores/{storeId}/reviews/{orderId}`) e de
/// produtos (`products/{productId}/reviews/{orderId}`).
///
/// Cada avaliação soma a nota no resumo do documento avaliado
/// (`ratingSum`, `ratingCount`) na mesma gravação. As regras do Firestore
/// conferem que o pedido foi entregue a quem avaliou e que a soma bate.
class ReviewRepository {
  ReviewRepository(this._firestore);

  final FirestoreService _firestore;

  /// Avaliações de um produto ou loja, das mais recentes para as mais
  /// antigas. Sem [limit], traz todas.
  Stream<List<Review>> watch(ReviewSubject subject, {int? limit}) {
    final query = _reviews(subject).orderBy('createdAt', descending: true);
    return (limit == null ? query : query.limit(limit))
        .snapshots()
        .map((s) => _firestore.fromQuery(s, Review.fromMap));
  }

  Stream<List<Review>> watchByStore(String storeId, {int limit = 50}) =>
      watch((target: ReviewTarget.store, id: storeId), limit: limit);

  /// `true` se o pedido já avaliou este produto/loja.
  Future<bool> exists(ReviewSubject subject, String orderId) async {
    final doc = await _reviews(subject).doc(orderId).get();
    return doc.exists;
  }

  /// Grava a avaliação e soma a nota no resumo do produto/loja.
  Future<void> submitFor(ReviewSubject subject, Review review) async {
    if (review.rating < 1 || review.rating > 5) {
      throw const AppException('Escolha de 1 a 5 estrelas.');
    }
    if (review.comment.trim().length > 500) {
      throw const AppException('O comentário pode ter até 500 caracteres.');
    }
    try {
      final batch = _firestore.db.batch();
      batch.set(_reviews(subject).doc(review.orderId), {
        ...review.toMap(),
        'comment': review.comment.trim(),
        'createdAt': FieldValue.serverTimestamp(),
      });
      batch.update(_parent(subject), {
        'ratingSum': FieldValue.increment(review.rating),
        'ratingCount': FieldValue.increment(1),
        'lastReviewId': review.orderId,
      });
      await batch.commit();
    } on FirebaseException catch (e) {
      throw AppException(
        e.code == 'permission-denied'
            ? 'Este pedido já foi avaliado ou ainda não foi entregue.'
            : 'Não foi possível enviar sua avaliação. Tente novamente.',
      );
    }
  }

  /// Avaliação da loja de um pedido entregue (usada em "Meus pedidos").
  Future<void> submit({required String storeId, required Review review}) =>
      submitFor((target: ReviewTarget.store, id: storeId), review);

  CollectionReference<Map<String, dynamic>> _reviews(ReviewSubject subject) =>
      _firestore.collection(switch (subject.target) {
        ReviewTarget.store => FirestorePaths.reviews(subject.id),
        ReviewTarget.product => FirestorePaths.productReviews(subject.id),
      });

  DocumentReference<Map<String, dynamic>> _parent(ReviewSubject subject) =>
      _firestore
          .collection(switch (subject.target) {
            ReviewTarget.store => FirestorePaths.stores,
            ReviewTarget.product => FirestorePaths.products,
          })
          .doc(subject.id);
}
