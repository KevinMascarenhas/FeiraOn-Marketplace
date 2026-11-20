import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/models/offer.dart';
import '../../utils/app_exception.dart';
import '../services/firestore_service.dart';

/// Ofertas (`offers/{offerId}`). A vitrine lê as ofertas pelo
/// `CatalogLoader`; aqui ficam as operações do painel do lojista.
class OfferRepository {
  OfferRepository(this._firestore);

  final FirestoreService _firestore;

  CollectionReference<Map<String, dynamic>> get _offers =>
      _firestore.collection(FirestorePaths.offers);

  /// Todas as ofertas da loja (ativas, pausadas e vencidas).
  Stream<List<Offer>> watchByStore(String storeId) => _offers
      .where('storeId', isEqualTo: storeId)
      .orderBy('endsAt', descending: true)
      .snapshots()
      .map((s) => _firestore.fromQuery(s, Offer.fromMap));

  Future<String> create(Offer offer) => _guard(() async {
    if (offer.offerPriceCents >= offer.originalPriceCents) {
      throw const AppException(
        'O preço da oferta precisa ser menor que o preço normal.',
      );
    }
    final ref = await _offers.add({
      ...offer.toMap(),
      'createdAt': FieldValue.serverTimestamp(),
    });
    return ref.id;
  });

  Future<void> update(Offer offer) => _guard(
    () => _offers.doc(offer.id).update(offer.toMap()..remove('createdAt')),
  );

  Future<void> setActive(String offerId, bool isActive) =>
      _guard(() => _offers.doc(offerId).update({'isActive': isActive}));

  Future<void> delete(String offerId) =>
      _guard(() => _offers.doc(offerId).delete());

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on FirebaseException {
      throw const AppException(
        'Não foi possível salvar a oferta. Verifique sua conexão.',
      );
    }
  }
}
