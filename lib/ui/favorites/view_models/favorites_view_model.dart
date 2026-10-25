import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/providers.dart';
import '../../../domain/models/listings.dart';

/// Ids favoritados pelo usuário (produtos, lojas e polos).
class FavoritesState {
  const FavoritesState({
    this.productIds = const {},
    this.storeIds = const {},
    this.hubIds = const {},
  });

  final Set<String> productIds;
  final Set<String> storeIds;
  final Set<String> hubIds;

  bool isProduct(String id) => productIds.contains(id);
  bool isStore(String id) => storeIds.contains(id);
  bool isHub(String id) => hubIds.contains(id);

  FavoritesState copyWith({
    Set<String>? productIds,
    Set<String>? storeIds,
    Set<String>? hubIds,
  }) => FavoritesState(
    productIds: productIds ?? this.productIds,
    storeIds: storeIds ?? this.storeIds,
    hubIds: hubIds ?? this.hubIds,
  );
}

/// ViewModel GLOBAL de favoritos (não é autoDispose): o coração fica
/// igual em todas as telas.
///
/// No MVP fica só na memória do app, começando com os favoritos do
/// protótipo. Depois pode ser salvo em `users/{uid}/favorites`.
class FavoritesViewModel extends Notifier<FavoritesState> {
  @override
  FavoritesState build() {
    final catalog = ref.read(catalogRepositoryProvider);
    return FavoritesState(
      productIds: {...catalog.initialFavoriteProductIds()},
      storeIds: {...catalog.initialFavoriteStoreIds()},
    );
  }

  /// Alterna o favorito e devolve `true` se ficou favoritado.
  bool toggleProduct(String id) {
    final ids = {...state.productIds};
    final added = ids.add(id);
    if (!added) ids.remove(id);
    state = state.copyWith(productIds: ids);
    return added;
  }

  bool toggleStore(String id) {
    final ids = {...state.storeIds};
    final added = ids.add(id);
    if (!added) ids.remove(id);
    state = state.copyWith(storeIds: ids);
    return added;
  }

  bool toggleHub(String id) {
    final ids = {...state.hubIds};
    final added = ids.add(id);
    if (!added) ids.remove(id);
    state = state.copyWith(hubIds: ids);
    return added;
  }

  void clearProducts() => state = state.copyWith(productIds: {});

  void clearStores() => state = state.copyWith(storeIds: {});

  /// Restaura um estado anterior (botão "Desfazer").
  void restore(FavoritesState previous) => state = previous;
}

final favoritesViewModelProvider =
    NotifierProvider<FavoritesViewModel, FavoritesState>(
      FavoritesViewModel.new,
    );

/// Aba selecionada em Favoritos (0 = produtos, 1 = lojas) e texto da busca.
class FavoritesScreenState {
  const FavoritesScreenState({this.tab = 0, this.query = ''});

  final int tab;
  final String query;
}

class FavoritesScreenViewModel extends Notifier<FavoritesScreenState> {
  @override
  FavoritesScreenState build() => const FavoritesScreenState();

  void selectTab(int tab) =>
      state = FavoritesScreenState(tab: tab, query: state.query);

  void search(String query) =>
      state = FavoritesScreenState(tab: state.tab, query: query);
}

final favoritesScreenViewModelProvider =
    NotifierProvider.autoDispose<
      FavoritesScreenViewModel,
      FavoritesScreenState
    >(FavoritesScreenViewModel.new);

/// Produtos favoritados, já filtrados pela busca da tela.
final favoriteProductsProvider = Provider.autoDispose<List<ProductListing>>((
  ref,
) {
  final ids = ref.watch(favoritesViewModelProvider).productIds;
  final query = ref.watch(favoritesScreenViewModelProvider).query;
  final catalog = ref.watch(catalogRepositoryProvider);
  final items = catalog.allProducts().where((p) => ids.contains(p.id));
  return _filter(items, query, (p) => '${p.name} ${p.product.storeName}');
});

/// Lojas favoritadas, já filtradas pela busca da tela.
final favoriteStoresProvider = Provider.autoDispose<List<StoreListing>>((ref) {
  final ids = ref.watch(favoritesViewModelProvider).storeIds;
  final query = ref.watch(favoritesScreenViewModelProvider).query;
  final catalog = ref.watch(catalogRepositoryProvider);
  final items = catalog.allStores().where((s) => ids.contains(s.id));
  return _filter(items, query, (s) => '${s.name} ${s.segment}');
});

List<T> _filter<T>(Iterable<T> items, String query, String Function(T) text) {
  final q = query.trim().toLowerCase();
  if (q.isEmpty) return items.toList();
  return items.where((i) => text(i).toLowerCase().contains(q)).toList();
}
