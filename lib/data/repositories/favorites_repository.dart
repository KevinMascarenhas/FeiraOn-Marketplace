import 'package:cloud_firestore/cloud_firestore.dart';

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

  static FavoriteKind? _kindOf(String? name) {
    for (final kind in FavoriteKind.values) {
      if (kind.name == name) return kind;
    }
    return null;
  }
}
