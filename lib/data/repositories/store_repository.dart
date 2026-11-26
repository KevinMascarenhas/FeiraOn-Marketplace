import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/models/app_user.dart';
import '../../domain/models/store.dart';
import '../../utils/app_exception.dart';
import '../catalog/listing_codec.dart';
import '../services/firestore_service.dart';

class StoreRepository {
  StoreRepository(this._firestore);

  final FirestoreService _firestore;

  CollectionReference<Map<String, dynamic>> get _stores =>
      _firestore.collection(FirestorePaths.stores);

  Stream<List<Store>> watchActive() => _stores
      .where('isActive', isEqualTo: true)
      .orderBy('name')
      .snapshots()
      .map((s) => _firestore.fromQuery(s, Store.fromMap));

  Future<Store?> fetchById(String id) async {
    final doc = await _stores.doc(id).get();
    return doc.exists ? _firestore.fromDoc(doc, Store.fromMap) : null;
  }

  Stream<Store?> watchById(String id) => _stores
      .doc(id)
      .snapshots()
      .map((doc) => doc.exists ? _firestore.fromDoc(doc, Store.fromMap) : null);

  /// Campos de vitrine da loja (segmento etc.), para o formulário do painel.
  Stream<Map<String, dynamic>> watchRawById(String id) => _stores
      .doc(id)
      .snapshots()
      .map((doc) => FirestoreService.normalize(doc.data() ?? const {}));

  // --- Área do lojista ---

  /// Cadastra a loja do usuário e o transforma em lojista, numa única
  /// gravação atômica (`stores/{id}` + `users/{uid}.role/storeId`).
  ///
  /// [segment] é o texto de vitrine exibido nos cards (ex.: "Hortifruti e
  /// temperos"), ver `ListingCodec`.
  Future<String> createForOwner({
    required String uid,
    required Store store,
    required String segment,
  }) => _guard(
    permissionMessage:
        'O cadastro foi recusado. Confirme seu e-mail (link enviado no '
        'cadastro) e veja se sua conta já não tem uma loja.',
    () async {
    final ref = _stores.doc();
    final batch = _firestore.db.batch();
    batch.set(ref, {
      ...store.toMap(),
      'ownerId': uid,
      'isActive': true,
      'ratingSum': 0,
      'segment': segment,
      'initials': ListingCodec.initialsOf(store.name),
      'neighborhood': store.address?.neighborhood,
      'createdAt': FieldValue.serverTimestamp(),
    });
    batch.update(_firestore.collection(FirestorePaths.users).doc(uid), {
      'role': UserRole.seller.name,
      'storeId': ref.id,
    });
    await batch.commit();
    return ref.id;
  },
  );

  /// Atualiza os dados da loja (painel do lojista).
  Future<void> update(Store store, {String? segment}) => _guard(
    () => _stores.doc(store.id).update({
      ...store.toMap()
        ..remove('createdAt')
        ..remove('ownerId')
        ..remove('isActive')
        ..remove('ratingAverage')
        ..remove('ratingCount'),
      'initials': ListingCodec.initialsOf(store.name),
      'neighborhood': store.address?.neighborhood,
      'openLabel': store.isOpen ? 'Aberto agora' : 'Fechado agora',
      'segment': ?segment,
    }),
  );

  /// Liga/desliga "Aberto agora".
  Future<void> setOpen(String storeId, bool isOpen) => _guard(
    () => _stores.doc(storeId).update({
      'isOpen': isOpen,
      'openLabel': isOpen ? 'Aberto agora' : 'Fechado agora',
    }),
  );

  Future<T> _guard<T>(
    Future<T> Function() action, {
    String permissionMessage =
        'Você não tem permissão para alterar esta loja.',
  }) async {
    try {
      return await action();
    } on FirebaseException catch (e) {
      // Antes toda falha virava "verifique sua conexão", o que escondia
      // recusas das regras do Firestore (e-mail não confirmado etc.).
      throw AppException(
        e.code == 'permission-denied'
            ? permissionMessage
            : 'Não foi possível salvar os dados da loja. Verifique sua '
                  'conexão.',
      );
    }
  }
}
