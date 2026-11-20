import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/providers.dart';
import '../../../domain/models/listings.dart';

/// Dados da Home. A tela só lê; as ações (favoritar, abrir loja...) usam
/// os ViewModels globais de favoritos e carrinho.
class HomeData {
  const HomeData({
    required this.categories,
    required this.offers,
    required this.stores,
  });

  /// Atalhos de categoria (o último atalho, "Mais", abre a tela completa).
  final List<CategorySummary> categories;
  final List<ProductListing> offers;
  final List<StoreListing> stores;
}

final homeViewModelProvider = Provider.autoDispose<HomeData>((ref) {
  final catalog = ref.watch(catalogRepositoryProvider);
  const shortcutIds = [
    'moda',
    'eletronicos',
    'casa',
    'beleza',
    'esportes',
    'alimentacao',
    'ferramentas',
  ];
  final shortcuts = [for (final id in shortcutIds) ?catalog.categoryById(id)];
  return HomeData(
    // Categorias criadas no Firestore com outros ids: usa as primeiras.
    categories: shortcuts.length >= 4
        ? shortcuts
        : catalog.categories().take(shortcutIds.length).toList(),
    offers: catalog.nearbyOffers(),
    stores: catalog.nearbyStores(),
  );
});
