import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../domain/models/listings.dart';
import '../../../routing/routes.dart';
import '../../cart/view_models/cart_view_model.dart';
import '../../favorites/view_models/favorites_view_model.dart';
import 'ui_kit.dart';

/// Ações repetidas em várias telas (cards de produto e loja).
/// Só repassam o evento para os ViewModels e mostram o aviso.

void addToCart(BuildContext context, WidgetRef ref, ProductListing listing) {
  if (!listing.product.inStock) {
    showAppSnack(context, 'Produto indisponível no momento.');
    return;
  }
  ref.read(cartViewModelProvider.notifier).add(listing.product);
  showAppSnack(
    context,
    '${listing.name} no carrinho',
    actionLabel: 'Ver carrinho',
    onAction: () => context.push(Routes.cart),
  );
}

void toggleFavoriteProduct(
  BuildContext context,
  WidgetRef ref,
  ProductListing listing,
) {
  final viewModel = ref.read(favoritesViewModelProvider.notifier);
  final previous = ref.read(favoritesViewModelProvider);
  final added = viewModel.toggleProduct(listing.id);
  showAppSnack(
    context,
    added ? 'Salvo nos favoritos' : 'Removido dos favoritos',
    actionLabel: 'Desfazer',
    onAction: () => viewModel.restore(previous),
  );
}

void toggleFavoriteStore(
  BuildContext context,
  WidgetRef ref,
  StoreListing store,
) {
  final viewModel = ref.read(favoritesViewModelProvider.notifier);
  final previous = ref.read(favoritesViewModelProvider);
  final added = viewModel.toggleStore(store.id);
  showAppSnack(
    context,
    added
        ? '${store.name} nos favoritos'
        : '${store.name} removida dos favoritos',
    actionLabel: 'Desfazer',
    onAction: () => viewModel.restore(previous),
  );
}

/// Recursos que ainda não existem no app (WhatsApp, mapa, avaliações...).
void showComingSoon(BuildContext context, String feature) =>
    showAppSnack(context, '$feature estará disponível em breve.');
