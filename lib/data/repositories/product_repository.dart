import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/models/product.dart';
import '../../utils/text_utils.dart';
import '../services/firestore_service.dart';

class ProductRepository {
  ProductRepository(this._firestore);

  final FirestoreService _firestore;

  Query<Map<String, dynamic>> get _active => _firestore
      .collection(FirestorePaths.products)
      .where('isActive', isEqualTo: true);

  /// Vitrine da Home: produtos mais recentes de todas as lojas.
  Stream<List<Product>> watchLatest({int limit = 30}) => _active
      .orderBy('createdAt', descending: true)
      .limit(limit)
      .snapshots()
      .map((s) => _firestore.fromQuery(s, Product.fromMap));

  Stream<List<Product>> watchByCategory(String categoryId) => _active
      .where('categoryId', isEqualTo: categoryId)
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((s) => _firestore.fromQuery(s, Product.fromMap));

  Stream<List<Product>> watchByStore(String storeId) => _active
      .where('storeId', isEqualTo: storeId)
      .orderBy('name')
      .snapshots()
      .map((s) => _firestore.fromQuery(s, Product.fromMap));

  /// Busca por prefixo de palavra (ver `buildSearchKeywords`).
  Stream<List<Product>> search(String query, {int limit = 40}) {
    final terms = normalizeText(query).split(RegExp(r'\s+'));
    final term = terms.firstWhere((t) => t.length >= 2, orElse: () => '');
    if (term.isEmpty) return Stream.value(const []);
    return _active
        .where('searchKeywords', arrayContains: term)
        .limit(limit)
        .snapshots()
        .map((s) => _firestore.fromQuery(s, Product.fromMap));
  }

  Future<Product?> fetchById(String id) async {
    final doc = await _firestore
        .collection(FirestorePaths.products)
        .doc(id)
        .get();
    return doc.exists ? _firestore.fromDoc(doc, Product.fromMap) : null;
  }

  // --- Painel do lojista (próxima etapa) ---

  Future<String> create(Product product) async {
    final ref = await _firestore.collection(FirestorePaths.products).add({
      ...product.toMap(),
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return ref.id;
  }

  Future<void> update(Product product) =>
      _firestore.collection(FirestorePaths.products).doc(product.id).update({
        ...product.toMap()..remove('createdAt'),
        'updatedAt': FieldValue.serverTimestamp(),
      });
}
