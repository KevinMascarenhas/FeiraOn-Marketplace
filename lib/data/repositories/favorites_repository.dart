import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/models/app_notification.dart';
import '../../domain/models/price_alert.dart';
import '../../utils/app_exception.dart';
import '../services/firestore_service.dart';

/// Tipo do item favoritado.
enum FavoriteKind { product, store, hub }

/// Favorito salvo em `users/{uid}/favorites/{kind}_{refId}`.
typedef FavoriteRef = ({FavoriteKind kind, String refId});

/// Favoritos do usuário logado. Visitantes guardam os favoritos só na
/// memória do app (ver `FavoritesViewModel`).
class FavoritesRepository {
  FavoritesRepository(this._firestore);

  final FirestoreService _firestore;

  CollectionReference<Map<String, dynamic>> _favorites(String uid) =>
      _firestore.collection(FirestorePaths.favorites(uid));

  static String docId(FavoriteKind kind, String refId) => '${kind.name}_$refId';

  Stream<List<FavoriteRef>> watch(String uid) =>
      _favorites(uid).snapshots().map(
        (s) => [
          for (final doc in s.docs)
            if (_kindOf(doc.data()['kind'] as String?) case final kind?)
              (kind: kind, refId: doc.data()['refId'] as String? ?? ''),
        ],
      );

  Future<void> add(String uid, FavoriteKind kind, String refId) =>
      _favorites(uid).doc(docId(kind, refId)).set({
        'kind': kind.name,
        'refId': refId,
        // Mantido por compatibilidade com o modelo da seção 3.9 do doc.
        if (kind == FavoriteKind.product) 'productId': refId,
        'createdAt': FieldValue.serverTimestamp(),
      });

  Future<void> remove(String uid, FavoriteKind kind, String refId) =>
      _favorites(uid).doc(docId(kind, refId)).delete();

  /// Substitui todos os favoritos de um tipo (usado pelo "Limpar" e pelo
  /// "Desfazer" da tela de favoritos).
  Future<void> replaceKind(
    String uid,
    FavoriteKind kind,
    Set<String> refIds,
  ) async {
    final current = await _favorites(
      uid,
    ).where('kind', isEqualTo: kind.name).get();
    final batch = _firestore.db.batch();
    final keep = <String>{};
    for (final doc in current.docs) {
      final refId = doc.data()['refId'] as String? ?? '';
      if (refIds.contains(refId)) {
        keep.add(refId);
      } else {
        batch.delete(doc.reference);
      }
    }
    for (final refId in refIds.difference(keep)) {
      batch.set(_favorites(uid).doc(docId(kind, refId)), {
        'kind': kind.name,
        'refId': refId,
        if (kind == FavoriteKind.product) 'productId': refId,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
  }

  // ---------------------------------------------------------------
  // Alertas de preço (campos extras no favorito do produto)
  // ---------------------------------------------------------------

  /// Alertas de preço do usuário, por id do produto.
  Stream<Map<String, PriceAlert>> watchPriceAlerts(String uid) => _favorites(uid)
      .where('kind', isEqualTo: FavoriteKind.product.name)
      .snapshots()
      .map(
        (s) => {
          for (final doc in s.docs)
            if (PriceAlert.fromFavorite(doc.data()) case final alert?)
              alert.productId: alert,
        },
      );

  /// Cria ou muda o alerta. Se o produto ainda não estava nos favoritos,
  /// ele é favoritado junto. Zera o último aviso, para o alerta novo
  /// avisar mesmo que o preço atual já esteja no alvo.
  Future<void> setPriceAlert(
    String uid,
    String productId,
    int targetPriceCents,
  ) async {
    final doc = _favorites(uid).doc(docId(FavoriteKind.product, productId));
    try {
      final current = await doc.get();
      await doc.set({
        'kind': FavoriteKind.product.name,
        'refId': productId,
        'productId': productId,
        if (!current.exists) 'createdAt': FieldValue.serverTimestamp(),
        'targetPriceCents': targetPriceCents,
        'alertedPriceCents': FieldValue.delete(),
      }, SetOptions(merge: true));
    } on FirebaseException {
      throw const AppException(
        'Não foi possível salvar o alerta. Verifique sua conexão.',
      );
    }
  }

  /// Remove o alerta e mantém o produto nos favoritos.
  Future<void> removePriceAlert(String uid, String productId) async {
    try {
      await _favorites(uid).doc(docId(FavoriteKind.product, productId)).update({
        'targetPriceCents': FieldValue.delete(),
        'alertedPriceCents': FieldValue.delete(),
      });
    } on FirebaseException {
      throw const AppException(
        'Não foi possível remover o alerta. Verifique sua conexão.',
      );
    }
  }

  /// Envia o aviso de preço, se ainda for o caso.
  ///
  /// Numa transação: relê o favorito, confere a regra do alerta
  /// (`PriceAlert.decide`), grava o preço avisado e cria o aviso em
  /// `users/{uid}/notifications`. Assim dois aparelhos abertos ao mesmo
  /// tempo não mandam o aviso duas vezes. Devolve `true` se avisou; nunca
  /// lança erro (o alerta é um extra).
  Future<bool> notifyPriceAlert(
    String uid, {
    required String productId,
    required int priceCents,
    required AppNotification notification,
  }) async {
    final favorite = _favorites(
      uid,
    ).doc(docId(FavoriteKind.product, productId));
    final notificationDoc = _firestore
        .collection(FirestorePaths.notifications(uid))
        .doc();
    try {
      return await _firestore.db.runTransaction((tx) async {
        final snapshot = await tx.get(favorite);
        final alert = PriceAlert.fromFavorite(snapshot.data() ?? const {});
        if (alert == null ||
            alert.decide(priceCents) != PriceAlertAction.notify) {
          return false;
        }
        tx.update(favorite, {'alertedPriceCents': priceCents});
        tx.set(notificationDoc, {
          ...notification.toMap(),
          'createdAt': FieldValue.serverTimestamp(),
        });
        return true;
      });
    } on FirebaseException {
      return false;
    }
  }

  /// O preço voltou para cima do alvo: libera o alerta para a próxima
  /// queda.
  Future<void> resetPriceAlert(String uid, String productId) async {
    try {
      await _favorites(uid).doc(docId(FavoriteKind.product, productId)).update({
        'alertedPriceCents': FieldValue.delete(),
      });
    } on FirebaseException {
      // Tenta de novo na próxima mudança do catálogo.
    }
  }

  static FavoriteKind? _kindOf(String? name) {
    for (final kind in FavoriteKind.values) {
      if (kind.name == name) return kind;
    }
    return null;
  }
}
