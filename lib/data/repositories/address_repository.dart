import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/models/address.dart';
import '../../utils/app_exception.dart';
import '../services/firestore_service.dart';

/// Endereços salvos do usuário (`users/{uid}/addresses/{addressId}`).
class AddressRepository {
  AddressRepository(this._firestore);

  final FirestoreService _firestore;

  CollectionReference<Map<String, dynamic>> _addresses(String uid) =>
      _firestore.collection(FirestorePaths.addresses(uid));

  /// Endereços com o padrão primeiro.
  Stream<List<Address>> watch(String uid) =>
      _addresses(uid).snapshots().map((s) {
        final list = [
          for (final doc in s.docs)
            Address.fromMap(FirestoreService.normalize(doc.data()), id: doc.id),
        ];
        list.sort((a, b) {
          if (a.isDefault != b.isDefault) return a.isDefault ? -1 : 1;
          return a.label.compareTo(b.label);
        });
        return list;
      });

  /// Cria (id vazio) ou atualiza o endereço. Se ele for o padrão, os
  /// outros deixam de ser.
  Future<String> save(String uid, Address address) => _guard(() async {
    final collection = _addresses(uid);
    final ref = address.id.isEmpty
        ? collection.doc()
        : collection.doc(address.id);
    final batch = _firestore.db.batch();
    if (address.isDefault) {
      final defaults = await collection
          .where('isDefault', isEqualTo: true)
          .get();
      for (final doc in defaults.docs) {
        if (doc.id != ref.id) batch.update(doc.reference, {'isDefault': false});
      }
    }
    batch.set(ref, address.toMap());
    await batch.commit();
    return ref.id;
  });

  Future<void> delete(String uid, String addressId) =>
      _guard(() => _addresses(uid).doc(addressId).delete());

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on FirebaseException {
      throw const AppException(
        'Não foi possível salvar o endereço. Verifique sua conexão.',
      );
    }
  }
}
