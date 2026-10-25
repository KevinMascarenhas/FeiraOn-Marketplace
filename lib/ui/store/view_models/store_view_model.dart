import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/providers.dart';
import '../../../domain/models/listings.dart';

class StoreDetail {
  const StoreDetail({required this.store, required this.products});

  final StoreListing store;
  final List<ProductListing> products;
}

/// Loja + vitrine (rota `/loja/:id`). `null` = loja não encontrada.
final storeDetailProvider = Provider.autoDispose.family<StoreDetail?, String>((
  ref,
  storeId,
) {
  final catalog = ref.watch(catalogRepositoryProvider);
  final store = catalog.storeById(storeId);
  if (store == null) return null;
  return StoreDetail(store: store, products: catalog.productsOfStore(storeId));
});

/// Abas da página da loja.
enum StoreTab { products, about, reviews }

class StorePageState {
  const StorePageState({this.tab = StoreTab.products, this.following = false});

  final StoreTab tab;
  final bool following;
}

/// Estado da página da loja (aba aberta e botão "Seguir").
class StorePageViewModel extends Notifier<StorePageState> {
  @override
  StorePageState build() => const StorePageState();

  void selectTab(StoreTab tab) =>
      state = StorePageState(tab: tab, following: state.following);

  /// Devolve `true` se passou a seguir.
  bool toggleFollow() {
    state = StorePageState(tab: state.tab, following: !state.following);
    return state.following;
  }
}

final storePageViewModelProvider =
    NotifierProvider.autoDispose<StorePageViewModel, StorePageState>(
      StorePageViewModel.new,
    );
