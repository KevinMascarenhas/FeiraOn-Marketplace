import '../../domain/models/product_category.dart';
import '../services/firestore_service.dart';

class CategoryRepository {
  CategoryRepository(this._firestore);

  final FirestoreService _firestore;

  Stream<List<ProductCategory>> watchActive() => _firestore
      .collection(FirestorePaths.categories)
      .where('isActive', isEqualTo: true)
      .orderBy('sortOrder')
      .snapshots()
      .map((s) => _firestore.fromQuery(s, ProductCategory.fromMap));
}
