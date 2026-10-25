import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/providers.dart';
import '../../../domain/models/listings.dart';

class ProductDetail {
  const ProductDetail({required this.listing, this.store});

  final ProductListing listing;
  final StoreListing? store;
}

/// Produto + loja (rota `/produto/:id`). `null` = produto não encontrado.
final productDetailProvider = Provider.autoDispose
    .family<ProductDetail?, String>((ref, productId) {
      final catalog = ref.watch(catalogRepositoryProvider);
      final listing = catalog.productById(productId);
      if (listing == null) return null;
      return ProductDetail(
        listing: listing,
        store: catalog.storeById(listing.storeId),
      );
    });
