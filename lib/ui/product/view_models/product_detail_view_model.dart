import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/providers.dart';
import '../../../domain/models/product.dart';

/// Carrega o produto pelo id (parâmetro da rota `/produto/:id`).
final productDetailProvider =
    FutureProvider.autoDispose.family<Product?, String>(
  (ref, productId) =>
      ref.watch(productRepositoryProvider).fetchById(productId),
);
