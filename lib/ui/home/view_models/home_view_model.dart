import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/providers.dart';
import '../../../domain/models/app_config.dart';
import '../../../domain/models/listings.dart';

/// Dados da Home. A tela só lê; as ações (favoritar, abrir loja...) usam
/// os ViewModels globais de favoritos e carrinho.
class HomeData {
  const HomeData({
    required this.categories,
    required this.offers,
    required this.stores,
    this.banner = const BannerContent(),
    this.storeCount = 0,
    this.deliveryStoreCount = 0,
    this.deliveryNeighborhoods = const [],
    this.isLoading = false,
    this.hasLocation = false,
  });

  /// Já temos a localização do usuário ("Lojas próximas" depende dela).
  final bool hasLocation;

  /// Banner do topo (`app_config/home.heroBanner`).
  final BannerContent banner;

  /// Lojas ativas no app.
  final int storeCount;

  /// Lojas que fazem entrega e alguns bairros delas (faixa de entrega).
  final int deliveryStoreCount;
  final List<String> deliveryNeighborhoods;

  /// Catálogo ainda não carregou.
  final bool isLoading;

  /// Atalhos de categoria (o último atalho, "Mais", abre a tela completa).
  final List<CategorySummary> categories;
  final List<ProductListing> offers;

  /// Lojas a até [nearbyRadiusKm] do usuário, da mais perto à mais longe.
  final List<StoreListing> stores;

  static const nearbyRadiusKm = 2.0;
}

final homeViewModelProvider = Provider.autoDispose<HomeData>((ref) {
  final catalog = ref.watch(catalogRepositoryProvider);
  final delivery = [
    for (final s in catalog.allStores())
      if (s.store.offersDelivery) s,
  ];
  return HomeData(
    // As primeiras categorias pela ordem (`sortOrder`) definida no banco.
    categories: catalog.categories().take(7).toList(),
    offers: catalog.nearbyOffers(),
    stores: catalog.nearbyStores(maxKm: HomeData.nearbyRadiusKm),
    hasLocation: ref.watch(userPositionProvider) != null,
    banner: ref.watch(homeConfigProvider).value?.heroBanner ??
        const BannerContent(),
    storeCount: catalog.allStores().length,
    deliveryStoreCount: delivery.length,
    deliveryNeighborhoods: {
      for (final s in delivery) s.neighborhood,
    }.take(2).toList(),
    isLoading: ref.watch(catalogLoadingProvider),
  );
});
