import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/providers.dart';
import '../../../domain/models/listings.dart';
import '../../../domain/models/review.dart';
import '../../../domain/models/store.dart';
import '../../../utils/formatters.dart';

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

/// Avaliações mais recentes da loja (`stores/{id}/reviews`).
final storeReviewsProvider = StreamProvider.autoDispose
    .family<List<Review>, String>(
      (ref, storeId) =>
          ref.watch(reviewRepositoryProvider).watchByStore(storeId),
    );

/// Endereço completo para exibir e abrir no mapa.
String storeAddressText(StoreListing store) {
  final a = store.store.address;
  if (a == null || a.street.isEmpty) {
    return '${store.name}, ${store.neighborhood}, Feira de Santana - BA';
  }
  return '${a.street}, ${a.number} - ${a.neighborhood}, ${a.city} - ${a.state}';
}

/// Título da faixa de entrega da loja.
String deliveryTitle(Store store) {
  if (!store.offersDelivery) return 'Só retirada na loja';
  return store.deliveryFeeCents == 0
      ? 'Entrega grátis'
      : 'Entrega por ${formatPrice(store.deliveryFeeCents)}';
}

/// Linha de apoio da faixa de entrega (pedido mínimo, retirada).
String deliverySubtitle(Store store) {
  final parts = <String>[
    if (store.minOrderCents > 0)
      'Pedido mínimo ${formatPrice(store.minOrderCents)}',
    if (store.offersDelivery && store.offersPickup) 'ou retire no balcão',
    if (!store.offersDelivery) 'Combine a retirada com a loja',
  ];
  return parts.isEmpty ? 'Pague na entrega' : parts.join(' • ');
}

/// "Presencial & Delivery", "Só delivery" ou "Só presencial".
String serviceModeLabel(Store store) => switch ((
  store.offersPickup,
  store.offersDelivery,
)) {
  (true, true) => 'Presencial & Delivery',
  (false, true) => 'Só delivery',
  _ => 'Só presencial',
};
