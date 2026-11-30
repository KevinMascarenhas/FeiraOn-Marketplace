import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/models/listings.dart';
import '../../domain/models/offer.dart';
import '../repositories/catalog_repository.dart';
import '../services/firestore_service.dart';
import 'listing_codec.dart';

/// Lê do Firestore as coleções da vitrine (`stores`, `products`, `offers`,
/// `categories` e `hubs`) e emite um [CatalogRepository] novo a cada
/// mudança em qualquer uma delas.
///
/// O catálogo de Feira de Santana cabe na memória (centenas de produtos),
/// então carregamos tudo uma vez e as buscas/filtros rodam no app — sem
/// precisar de um índice composto por combinação de filtro.
class CatalogLoader {
  CatalogLoader(this._firestore);

  final FirestoreService _firestore;

  Stream<CatalogRepository> watch() {
    final sources = <Stream<List<CatalogDoc>>>[
      _watch(
        _firestore
            .collection(FirestorePaths.stores)
            .where('isActive', isEqualTo: true),
      ),
      _watch(
        _firestore
            .collection(FirestorePaths.products)
            .where('isActive', isEqualTo: true),
      ),
      _watch(
        _firestore
            .collection(FirestorePaths.offers)
            .where('isActive', isEqualTo: true),
      ),
      _watch(_firestore.collection(FirestorePaths.categories)),
      _watch(_firestore.collection(FirestorePaths.hubs)),
    ];
    return _combineLatest(sources).map(
      (lists) => build(
        stores: lists[0],
        products: lists[1],
        offers: lists[2],
        categories: lists[3],
        hubs: lists[4],
      ),
    );
  }

  Stream<List<CatalogDoc>> _watch(Query<Map<String, dynamic>> query) =>
      query.snapshots().map(
        (s) => [
          for (final doc in s.docs)
            (id: doc.id, data: FirestoreService.normalize(doc.data())),
        ],
      );

  /// Monta o catálogo a partir dos documentos já normalizados.
  /// Público para ser testado sem Firestore.
  static CatalogRepository build({
    required List<CatalogDoc> stores,
    required List<CatalogDoc> products,
    required List<CatalogDoc> offers,
    required List<CatalogDoc> categories,
    required List<CatalogDoc> hubs,
    DateTime? now,
  }) {
    final at = now ?? DateTime.now();

    // Categorias ativas, na ordem definida.
    final categoryDocs = [
      for (final c in categories)
        if (c.data['isActive'] as bool? ?? true) c,
    ]..sort((a, b) => _sortOrder(a).compareTo(_sortOrder(b)));

    // Lojas visíveis.
    final storeDocs = [...stores]
      ..sort((a, b) => _sortOrder(a).compareTo(_sortOrder(b)));
    final storeIds = {for (final s in storeDocs) s.id};

    // Ofertas válidas agora (no máximo uma por produto: a de menor preço).
    final offerList = [for (final o in offers) Offer.fromMap(o.id, o.data)];
    final offerByProduct = <String, Offer>{};
    for (final offer in offerList.where((o) => o.isValidAt(at))) {
      final current = offerByProduct[offer.productId];
      if (current == null || offer.offerPriceCents < current.offerPriceCents) {
        offerByProduct[offer.productId] = offer;
      }
    }

    final categoryNames = {
      for (final c in categoryDocs) c.id: c.data['name'] as String? ?? '',
    };

    // Produtos ativos de lojas visíveis.
    final productDocs = [
      for (final p in products)
        if (storeIds.contains(p.data['storeId'])) p,
    ]..sort((a, b) => _sortOrder(a).compareTo(_sortOrder(b)));
    final productListings = [
      for (final p in productDocs)
        ListingCodec.productFromMap(
          p.id,
          p.data,
          offer: offerByProduct[p.id],
          categoryLabel: categoryNames[p.data['categoryId']] ?? '',
        ),
    ];

    final productsPerStore = <String, int>{};
    for (final p in productListings) {
      productsPerStore.update(p.storeId, (n) => n + 1, ifAbsent: () => 1);
    }

    final storeListings = [
      for (final s in storeDocs)
        ListingCodec.storeFromMap(
          s.id,
          s.data,
          productCount: productsPerStore[s.id] ?? 0,
        ),
    ];

    // Contagem real de lojas por categoria (0 quando não há nenhuma).
    final storesPerCategory = <String, int>{};
    for (final s in storeListings) {
      for (final c in s.store.categoryIds) {
        storesPerCategory.update(c, (n) => n + 1, ifAbsent: () => 1);
      }
    }
    final categoryListings = [
      for (final c in categoryDocs)
        ListingCodec.categoryFromMap(
          c.id,
          c.data,
          storeCount: storesPerCategory[c.id] ?? 0,
        ),
    ];

    final hubDocs = [...hubs]
      ..sort((a, b) => _sortOrder(a).compareTo(_sortOrder(b)));
    final hubListings = [
      for (final h in hubDocs) _withHubStores(h, storeListings),
    ];

    final featured = [
      for (final s in storeDocs)
        if (s.data['isFeatured'] == true) s.id,
    ];

    return CatalogRepository(
      products: productListings,
      stores: storeListings,
      hubs: hubListings,
      categories: categoryListings,
      offers: offerList,
      featuredStoreIds: featured.isEmpty ? null : featured,
    );
  }

  /// Lojas do polo (se o polo não lista, usa as lojas com `hubId` igual) e
  /// nota do polo: média das avaliações dessas lojas. Nada vem fixo do
  /// documento do polo, então a nota sempre bate com as avaliações.
  static CommercialHub _withHubStores(
    CatalogDoc doc,
    List<StoreListing> stores,
  ) {
    // Lojas listadas no polo + lojas que escolheram o polo no cadastro.
    final ids = {
      ...List<String>.from(doc.data['storeIds'] as List? ?? const []),
      for (final s in stores)
        if (s.hubId == doc.id) s.id,
    }.toList();
    var count = 0;
    var sum = 0.0;
    for (final s in stores) {
      if (s.reviewCount == 0 || !ids.contains(s.id)) continue;
      count += s.reviewCount;
      sum += s.rating * s.reviewCount;
    }
    // Só conta lojas que existem de verdade no catálogo.
    final known = {for (final s in stores) s.id};
    final present = [
      for (final id in ids)
        if (known.contains(id)) id,
    ];
    return ListingCodec.hubFromMap(doc.id, {
      ...doc.data,
      'storeIds': present,
      'storeCount': present.length,
      'rating': count == 0 ? 0 : sum / count,
      'reviewCount': count,
    });
  }

  static int _sortOrder(CatalogDoc doc) =>
      (doc.data['sortOrder'] as num?)?.toInt() ?? 1 << 30;
}

/// Documento já convertido (`Timestamp` -> `DateTime`).
typedef CatalogDoc = ({String id, Map<String, dynamic> data});

/// Emite a lista com o último valor de cada stream assim que todas
/// tiverem emitido pelo menos uma vez.
Stream<List<T>> _combineLatest<T>(List<Stream<T>> streams) {
  late final StreamController<List<T>> controller;
  final subscriptions = <StreamSubscription<T>>[];
  final values = List<T?>.filled(streams.length, null);
  final received = List<bool>.filled(streams.length, false);

  controller = StreamController<List<T>>(
    onListen: () {
      for (var i = 0; i < streams.length; i++) {
        subscriptions.add(
          streams[i].listen((value) {
            values[i] = value;
            received[i] = true;
            if (received.every((r) => r)) {
              controller.add(List<T>.from(values));
            }
          }, onError: controller.addError),
        );
      }
    },
    onCancel: () async {
      for (final s in subscriptions) {
        await s.cancel();
      }
    },
  );
  return controller.stream;
}
