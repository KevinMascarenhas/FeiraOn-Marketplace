import '../../domain/models/store.dart';
import '../services/firestore_service.dart';

class StoreRepository {
  StoreRepository(this._firestore);

  final FirestoreService _firestore;

  Stream<List<Store>> watchActive() => _firestore
      .collection(FirestorePaths.stores)
      .where('isActive', isEqualTo: true)
      .orderBy('name')
      .snapshots()
      .map((s) => _firestore.fromQuery(s, Store.fromMap));

  Future<Store?> fetchById(String id) async {
    final doc = await _firestore
        .collection(FirestorePaths.stores)
        .doc(id)
        .get();
    return doc.exists ? _firestore.fromDoc(doc, Store.fromMap) : null;
  }

  Stream<Store?> watchById(String id) => _firestore
      .collection(FirestorePaths.stores)
      .doc(id)
      .snapshots()
      .map((doc) => doc.exists ? _firestore.fromDoc(doc, Store.fromMap) : null);
}
