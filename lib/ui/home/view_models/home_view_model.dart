import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/providers.dart';
import '../../../domain/models/product.dart';
import '../../../domain/models/product_category.dart';
import '../../../domain/models/store.dart';

/// Estado da tela inicial: só o filtro de categoria escolhido.
/// Os dados vêm dos providers derivados abaixo, que reagem a esse estado.
class HomeViewModel extends Notifier<String?> {
  @override
  String? build() => null;

  /// Toca de novo na mesma categoria para limpar o filtro.
  void selectCategory(String? categoryId) =>
      state = state == categoryId ? null : categoryId;
}

final homeViewModelProvider =
    NotifierProvider.autoDispose<HomeViewModel, String?>(HomeViewModel.new);

final homeCategoriesProvider =
    StreamProvider.autoDispose<List<ProductCategory>>(
  (ref) => ref.watch(categoryRepositoryProvider).watchActive(),
);

final homeStoresProvider = StreamProvider.autoDispose<List<Store>>(
  (ref) => ref.watch(storeRepositoryProvider).watchActive(),
);

final homeProductsProvider = StreamProvider.autoDispose<List<Product>>((ref) {
  final categoryId = ref.watch(homeViewModelProvider);
  final repository = ref.watch(productRepositoryProvider);
  return categoryId == null
      ? repository.watchLatest()
      : repository.watchByCategory(categoryId);
});
