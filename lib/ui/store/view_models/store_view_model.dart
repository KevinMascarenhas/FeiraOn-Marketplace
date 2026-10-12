import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/providers.dart';
import '../../../domain/models/product.dart';
import '../../../domain/models/store.dart';

/// Dados da loja (rota `/loja/:id`).
final storeProvider = StreamProvider.autoDispose.family<Store?, String>(
  (ref, storeId) => ref.watch(storeRepositoryProvider).watchById(storeId),
);

/// Produtos ativos da loja.
final storeProductsProvider =
    StreamProvider.autoDispose.family<List<Product>, String>(
  (ref, storeId) => ref.watch(productRepositoryProvider).watchByStore(storeId),
);
