import 'package:cloud_firestore/cloud_firestore.dart';

import '../../utils/app_exception.dart';
import '../catalog/listing_codec.dart';
import '../demo/demo_catalog.dart';
import '../services/firestore_service.dart';

/// Popula o Firestore com os dados do protótipo do Stitch (lojas,
/// produtos, ofertas, categorias e polos), usando os mesmos ids do
/// `DemoCatalog`. Pode ser rodado mais de uma vez: sobrescreve os mesmos
/// documentos.
///
/// Só funciona para usuários com `role: admin` (ver `firestore.rules`).
/// Para virar admin, edite o seu documento em `users/{uid}` no console do
/// Firebase e troque `role` para `admin`.
class SeedRepository {
  SeedRepository(this._firestore);

  final FirestoreService _firestore;

  /// Quantos documentos foram gravados.
  Future<int> seedDemoCatalog() async {
    try {
      final writes =
          <(DocumentReference<Map<String, dynamic>>, Map<String, dynamic>)>[];
      final now = DateTime.now();

      for (final (i, category) in DemoCatalog.categories.indexed) {
        writes.add((
          _firestore.collection(FirestorePaths.categories).doc(category.id),
          ListingCodec.categoryToMap(category, sortOrder: i),
        ));
      }

      for (final (i, hub) in DemoCatalog.hubs.indexed) {
        writes.add((
          _firestore.collection(FirestorePaths.hubs).doc(hub.id),
          ListingCodec.hubToMap(hub, sortOrder: i),
        ));
      }

      for (final (i, store) in DemoCatalog.stores.indexed) {
        final featuredIndex = DemoCatalog.featuredStoreIds.indexOf(store.id);
        writes.add((
          _firestore.collection(FirestorePaths.stores).doc(store.id),
          {
            ...store.store.toMap(),
            ...ListingCodec.storeExtrasToMap(
              store,
              isFeatured: featuredIndex >= 0,
              sortOrder: featuredIndex >= 0 ? featuredIndex : 100 + i,
            ),
            'createdAt': FieldValue.serverTimestamp(),
          },
        ));
      }

      for (final (i, listing) in DemoCatalog.products.indexed) {
        // No protótipo o "de R$ ..." vem do card; no Firestore ele vira uma
        // oferta: o produto guarda o preço normal e a oferta, o promocional.
        final oldPrice = listing.oldPriceCents;
        final hasOffer = oldPrice != null && oldPrice > listing.priceCents;
        final product = hasOffer
            ? listing.product.copyWith(priceCents: oldPrice)
            : listing.product;

        final showcase = DemoCatalog.storeShowcaseIds[listing.storeId];
        final showcaseIndex = showcase?.indexOf(listing.id) ?? -1;
        writes.add((
          _firestore.collection(FirestorePaths.products).doc(listing.id),
          {
            ...product.toMap(),
            ...ListingCodec.productExtrasToMap(listing),
            'sortOrder': showcaseIndex >= 0 ? showcaseIndex : 100 + i,
            'createdAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          },
        ));

        if (hasOffer) {
          writes.add((
            _firestore
                .collection(FirestorePaths.offers)
                .doc('demo-${listing.id}'),
            {
              'storeId': listing.storeId,
              'storeName': listing.product.storeName,
              'productId': listing.id,
              'productName': listing.name,
              'imageUrl': listing.thumbUrl,
              'title': 'Oferta da semana',
              'description': '',
              'originalPriceCents': oldPrice,
              'offerPriceCents': listing.priceCents,
              'categoryId': listing.product.categoryId,
              'startsAt': now.subtract(const Duration(days: 1)),
              'endsAt': now.add(const Duration(days: 60)),
              'isActive': true,
              'createdAt': FieldValue.serverTimestamp(),
            },
          ));
        }
      }

      // Um batch aceita no máximo 500 operações.
      for (var start = 0; start < writes.length; start += 400) {
        final batch = _firestore.db.batch();
        for (final (ref, data) in writes.skip(start).take(400)) {
          batch.set(ref, data);
        }
        await batch.commit();
      }
      return writes.length;
    } on FirebaseException catch (e) {
      throw AppException(
        e.code == 'permission-denied'
            ? 'Só administradores podem popular o banco. Troque o seu "role" '
                  'para "admin" no console do Firebase.'
            : 'Não foi possível gravar os dados de demonstração.',
      );
    }
  }
}
