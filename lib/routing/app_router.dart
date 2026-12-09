import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/providers.dart';
import '../domain/models/address.dart';
import '../domain/models/review.dart';
import '../ui/auth/screens/login_screen.dart';
import '../ui/cart/screens/cart_screen.dart';
import '../ui/categories/screens/categories_screen.dart';
import '../ui/chat/screens/chat_inbox_screen.dart';
import '../ui/chat/screens/chat_screen.dart';
import '../ui/checkout/screens/checkout_screen.dart';
import '../ui/core/theme/app_colors.dart';
import '../ui/core/widgets/app_shell.dart';
import '../ui/core/widgets/wide_screen_frame.dart';
import '../ui/favorites/screens/favorites_screen.dart';
import '../ui/home/screens/home_screen.dart';
import '../ui/notifications/screens/notifications_screen.dart';
import '../ui/orders/screens/orders_screen.dart';
import '../ui/product/screens/product_detail_screen.dart';
import '../ui/profile/screens/addresses_screen.dart';
import '../ui/profile/screens/profile_edit_screen.dart';
import '../ui/profile/screens/profile_screen.dart';
import '../ui/reviews/screens/reviews_screen.dart';
import '../ui/search/screens/search_screen.dart';
import '../ui/seller/screens/product_form_screen.dart';
import '../ui/seller/screens/seller_dashboard_screen.dart';
import '../ui/seller/screens/seller_offers_screen.dart';
import '../ui/seller/screens/seller_orders_screen.dart';
import '../ui/seller/screens/seller_products_screen.dart';
import '../ui/seller/screens/store_form_screen.dart';
import '../ui/store/screens/store_screen.dart';
import '../ui/stores/screens/hub_screen.dart';
import '../ui/stores/screens/stores_screen.dart';
import 'routes.dart';

/// No computador, o conteúdo das telas de formulário e de leitura fica numa
/// coluna de [WideScreenFrame.readingWidth] px no centro, com o fundo e a
/// barra superior de ponta a ponta. [background] é o fundo da tela (para as
/// laterais emendarem sem costura). No celular não muda nada.
Widget _narrow(Widget screen, {Color background = AppColors.surface}) =>
    WideScreenFrame(
      maxWidth: WideScreenFrame.readingWidth,
      background: background,
      child: screen,
    );

/// Router único do app, exposto via Riverpod.
///
/// Fluxo de login opcional:
/// 1. Visitante navega livremente (abas, busca, loja, produto, carrinho).
/// 2. Ao abrir uma rota protegida (checkout) sem login, o `redirect`
///    manda para `/login?from=/checkout`.
/// 3. Quando o login acontece, o `refreshListenable` dispara o redirect
///    de novo e o usuário volta para onde estava (`from`).
final routerProvider = Provider<GoRouter>((ref) {
  final isLoggedIn = ValueNotifier<bool>(
    ref.read(authRepositoryProvider).currentUserId != null,
  );
  ref.onDispose(isLoggedIn.dispose);

  GoRoute tab(String path, Widget screen) =>
      GoRoute(path: path, builder: (context, state) => screen);

  late final GoRouter router;
  router = GoRouter(
    initialLocation: Routes.home,
    refreshListenable: isLoggedIn,
    debugLogDiagnostics: kDebugMode,
    redirect: (context, state) {
      final loggedIn =
          isLoggedIn.value ||
          ref.read(authRepositoryProvider).currentUserId != null;
      final location = state.matchedLocation;

      if (!loggedIn && Routes.requiresAuth(location)) {
        return Uri(
          path: Routes.login,
          queryParameters: {'from': state.uri.toString()},
        ).toString();
      }
      if (loggedIn && location == Routes.login) {
        final from = state.uri.queryParameters['from'];
        return (from != null && from.startsWith('/')) ? from : Routes.home;
      }
      return null;
    },
    routes: [
      // Abas: cada uma guarda a própria pilha de navegação.
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(navigationShell: shell),
        branches: [
          StatefulShellBranch(routes: [tab(Routes.home, const HomeScreen())]),
          StatefulShellBranch(
            routes: [tab(Routes.categories, const CategoriesScreen())],
          ),
          StatefulShellBranch(
            routes: [tab(Routes.stores, const StoresScreen())],
          ),
          StatefulShellBranch(
            routes: [tab(Routes.chat, const ChatInboxScreen())],
          ),
          // Favoritos e Pedidos ficam dentro da aba Perfil: a barra continua
          // visível, o Perfil fica marcado e o voltar retorna ao perfil.
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.profile,
                builder: (context, state) => const ProfileScreen(),
                routes: [
                  GoRoute(
                    path: Routes.favoritesSegment,
                    builder: (context, state) => const FavoritesScreen(),
                  ),
                  GoRoute(
                    path: Routes.ordersSegment,
                    builder: (context, state) => const OrdersScreen(),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
      // Telas empilhadas por cima das abas (com botão voltar).
      GoRoute(
        path: Routes.search,
        builder: (context, state) => SearchScreen(
          initialQuery: state.uri.queryParameters['q'] ?? '',
          categoryId: state.uri.queryParameters['categoria'],
          showStores: state.uri.queryParameters['aba'] == 'lojas',
        ),
      ),
      GoRoute(
        path: Routes.reviewsPattern,
        builder: (context, state) => _narrow(ReviewsScreen(
          target: ReviewTarget.fromSlug(state.pathParameters['tipo']),
          targetId: state.pathParameters['id']!,
        )),
      ),
      GoRoute(
        path: Routes.productPattern,
        builder: (context, state) =>
            _narrow(ProductDetailScreen(productId: state.pathParameters['id']!)),
      ),
      GoRoute(
        path: Routes.storePattern,
        builder: (context, state) =>
            StoreScreen(storeId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: Routes.hubPattern,
        builder: (context, state) =>
            HubScreen(hubId: state.pathParameters['id']!),
      ),
      // Chat cliente-loja (exige login). "loja" antes de ":id".
      GoRoute(
        path: Routes.chatWithStorePattern,
        builder: (context, state) =>
            _narrow(ChatScreen(storeId: state.pathParameters['storeId'])),
      ),
      GoRoute(
        path: Routes.chatPattern,
        builder: (context, state) =>
            _narrow(ChatScreen(chatId: state.pathParameters['id'])),
      ),
      GoRoute(
        path: Routes.cart,
        builder: (context, state) => _narrow(const CartScreen()),
      ),
      // Aberta a visitantes: a tela mostra o convite para entrar.
      GoRoute(
        path: Routes.notifications,
        builder: (context, state) => _narrow(const NotificationsScreen()),
      ),
      GoRoute(
        path: Routes.login,
        builder: (context, state) =>
            _narrow(LoginScreen(redirectTo: state.uri.queryParameters['from'])),
      ),
      GoRoute(
        path: Routes.checkout,
        builder: (context, state) => _narrow(
          const CheckoutScreen(),
          background: AppColors.surfacePage,
        ),
      ),
      // Perfil
      GoRoute(
        path: Routes.profileEdit,
        builder: (context, state) => _narrow(const ProfileEditScreen()),
      ),
      GoRoute(
        path: Routes.addresses,
        builder: (context, state) => _narrow(
          const AddressesScreen(),
          background: AppColors.surfacePage,
        ),
      ),
      GoRoute(
        path: Routes.addressNew,
        builder: (context, state) => _narrow(
          const AddressFormScreen(),
          background: AppColors.surfacePage,
        ),
      ),
      GoRoute(
        path: Routes.addressEdit,
        builder: (context, state) => _narrow(
          AddressFormScreen(
            address: state.extra is Address ? state.extra as Address : null,
          ),
          background: AppColors.surfacePage,
        ),
      ),
      // Área do lojista ("novo"/"nova" antes de ":id")
      GoRoute(
        path: Routes.seller,
        builder: (context, state) => const SellerDashboardScreen(),
      ),
      GoRoute(
        path: Routes.sellerSignup,
        builder: (context, state) => _narrow(const SellerSignupScreen()),
      ),
      GoRoute(
        path: Routes.sellerStore,
        builder: (context, state) => _narrow(const StoreSettingsScreen()),
      ),
      GoRoute(
        path: Routes.sellerProducts,
        builder: (context, state) => const SellerProductsScreen(),
      ),
      GoRoute(
        path: Routes.sellerProductNew,
        builder: (context, state) => _narrow(const ProductFormScreen()),
      ),
      GoRoute(
        path: Routes.sellerProductPattern,
        builder: (context, state) =>
            _narrow(ProductFormScreen(productId: state.pathParameters['id'])),
      ),
      GoRoute(
        path: Routes.sellerOrders,
        builder: (context, state) => const SellerOrdersScreen(),
      ),
      GoRoute(
        path: Routes.sellerOffers,
        builder: (context, state) => const SellerOffersScreen(),
      ),
      GoRoute(
        path: Routes.sellerOfferNew,
        builder: (context, state) =>
            _narrow(OfferFormScreen(productId: state.uri.queryParameters['produto'])),
      ),
      GoRoute(
        path: Routes.sellerOfferPattern,
        builder: (context, state) =>
            _narrow(OfferFormScreen(offerId: state.pathParameters['id'])),
      ),
    ],
  );

  ref.listen<AsyncValue<User?>>(authStateProvider, (_, next) {
    final loggedIn = next.value != null;
    isLoggedIn.value = loggedIn;

    final currentConfig = router.routerDelegate.currentConfiguration;
    if (currentConfig.isEmpty) return;

    final topState = router.state;
    if (loggedIn && topState.matchedLocation == Routes.login) {
      final from = topState.uri.queryParameters['from'];
      router.go((from != null && from.startsWith('/')) ? from : Routes.home);
    } else if (!loggedIn && Routes.requiresAuth(topState.matchedLocation)) {
      router.go(
        Uri(
          path: Routes.login,
          queryParameters: {'from': topState.uri.toString()},
        ).toString(),
      );
    }
  });

  return router;
});
