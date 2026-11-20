import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/models/product.dart';
import '../../utils/app_exception.dart';
import '../../utils/text_utils.dart';
import '../services/firestore_service.dart';
import '../services/storage_service.dart';

class ProductRepository {
  ProductRepository(this._firestore, [this._storage]);

  final FirestoreService _firestore;
  final StorageService? _storage;

  CollectionReference<Map<String, dynamic>> get _products =>
      _firestore.collection(FirestorePaths.products);

  Query<Map<String, dynamic>> get _active =>
      _products.where('isActive', isEqualTo: true);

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
    final doc = await _products.doc(id).get();
    return doc.exists ? _firestore.fromDoc(doc, Product.fromMap) : null;
  }

  // --- Painel do lojista ---

  /// Todos os produtos da loja, inclusive os pausados.
  Stream<List<Product>> watchAllOfStore(String storeId) =>
      _products.where('storeId', isEqualTo: storeId).snapshots().map((s) {
        final list = _firestore.fromQuery(s, Product.fromMap);
        list.sort(
          (a, b) => normalizeText(a.name).compareTo(normalizeText(b.name)),
        );
        return list;
      });

  /// Id novo para um produto (para enviar a foto antes de gravar).
  String newId() => _products.doc().id;

  /// Cria o produto com o id de [product] (ou um id novo, se vazio).
  /// [extras] são campos de vitrine opcionais (ex.: `sizes`).
  Future<String> create(
    Product product, {
    Map<String, dynamic> extras = const {},
  }) => _guard(() async {
    final ref = product.id.isEmpty
        ? _products.doc()
        : _products.doc(product.id);
    await ref.set({
      ...product.toMap(),
      ...extras,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return ref.id;
  });

  Future<void> update(
    Product product, {
    Map<String, dynamic> extras = const {},
  }) => _guard(
    () => _products.doc(product.id).update({
      ...product.toMap()..remove('createdAt'),
      ...extras,
      'updatedAt': FieldValue.serverTimestamp(),
    }),
  );

  /// Pausa ou reativa o produto na vitrine.
  Future<void> setActive(String productId, bool isActive) => _guard(
    () => _products.doc(productId).update({
      'isActive': isActive,
      'updatedAt': FieldValue.serverTimestamp(),
    }),
  );

  Future<void> delete(String productId) =>
      _guard(() => _products.doc(productId).delete());

  /// Envia uma foto do produto e devolve a URL pública.
  Future<String> uploadPhoto({
    required String storeId,
    required String productId,
    required Uint8List bytes,
  }) => _guard(() {
    final storage = _storage;
    if (storage == null) {
      throw const AppException('Upload de imagens indisponível.');
    }
    final name = DateTime.now().millisecondsSinceEpoch;
    return storage.uploadImage(
      path: 'stores/$storeId/products/$productId/$name.jpg',
      bytes: bytes,
    );
  });

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on FirebaseException {
      throw const AppException(
        'Não foi possível salvar o produto. Verifique sua conexão.',
      );
    }
  }
}
