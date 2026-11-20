import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/providers.dart';
import '../../../data/repositories/favorites_repository.dart';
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
/// - Visitante: os favoritos ficam só na memória do app.
/// - Logado: espelha `users/{uid}/favorites` em tempo real. Ao entrar na
///   conta, o que o visitante favoritou é enviado para o Firestore.
///
/// As alterações aparecem na hora (otimista) e são gravadas em seguida.
class FavoritesViewModel extends Notifier<FavoritesState> {
  StreamSubscription<List<FavoriteRef>>? _subscription;
  String? _listeningUid;

  @override
  FavoritesState build() {
    ref.onDispose(() => _subscription?.cancel());
    ref.listen(authStateProvider.select((s) => s.value?.uid), (_, uid) {
      _onUserChanged(uid);
    });
    final uid = ref.read(authStateProvider).value?.uid;
    if (uid != null) _listen(uid);
    return const FavoritesState();
  }

  void _onUserChanged(String? uid) {
    if (uid == _listeningUid) return;
    _subscription?.cancel();
    _subscription = null;
    _listeningUid = null;
    if (uid == null) {
      state = const FavoritesState();
      return;
    }
    // O que o visitante favoritou antes de entrar vai para a conta.
    _uploadGuestFavorites(uid, state);
    _listen(uid);
  }

  void _listen(String uid) {
    _listeningUid = uid;
    _subscription = ref
        .read(favoritesRepositoryProvider)
        .watch(uid)
        .listen(
          (refs) => state = FavoritesState(
            productIds: _idsOf(refs, FavoriteKind.product),
            storeIds: _idsOf(refs, FavoriteKind.store),
            hubIds: _idsOf(refs, FavoriteKind.hub),
          ),
          onError: (Object _) {},
        );
  }

  String? get _uid => ref.read(authStateProvider).value?.uid;

  /// Alterna o favorito e devolve `true` se ficou favoritado.
  bool toggleProduct(String id) => _toggle(FavoriteKind.product, id);

  bool toggleStore(String id) => _toggle(FavoriteKind.store, id);

  bool toggleHub(String id) => _toggle(FavoriteKind.hub, id);

  void clearProducts() {
    state = state.copyWith(productIds: {});
    _sync(FavoriteKind.product, const {});
  }

  void clearStores() {
    state = state.copyWith(storeIds: {});
    _sync(FavoriteKind.store, const {});
  }

  /// Restaura um estado anterior (botão "Desfazer").
  void restore(FavoritesState previous) {
    final current = state;
    state = previous;
    if (!_sameIds(current.productIds, previous.productIds)) {
      _sync(FavoriteKind.product, previous.productIds);
    }
    if (!_sameIds(current.storeIds, previous.storeIds)) {
      _sync(FavoriteKind.store, previous.storeIds);
    }
    if (!_sameIds(current.hubIds, previous.hubIds)) {
      _sync(FavoriteKind.hub, previous.hubIds);
    }
  }

  bool _toggle(FavoriteKind kind, String id) {
    final ids = {..._idsFor(state, kind)};
    final added = ids.add(id);
    if (!added) ids.remove(id);
    state = switch (kind) {
      FavoriteKind.product => state.copyWith(productIds: ids),
      FavoriteKind.store => state.copyWith(storeIds: ids),
      FavoriteKind.hub => state.copyWith(hubIds: ids),
    };

    final uid = _uid;
    if (uid != null) {
      final repository = ref.read(favoritesRepositoryProvider);
      final write = added
          ? repository.add(uid, kind, id)
          : repository.remove(uid, kind, id);
      write.catchError((_) {});
    }
    return added;
  }

  void _sync(FavoriteKind kind, Set<String> ids) {
    final uid = _uid;
    if (uid == null) return;
    ref
        .read(favoritesRepositoryProvider)
        .replaceKind(uid, kind, ids)
        .catchError((_) {});
  }

  void _uploadGuestFavorites(String uid, FavoritesState guest) {
    final repository = ref.read(favoritesRepositoryProvider);
    for (final id in guest.productIds) {
      repository.add(uid, FavoriteKind.product, id).catchError((_) {});
    }
    for (final id in guest.storeIds) {
      repository.add(uid, FavoriteKind.store, id).catchError((_) {});
    }
    for (final id in guest.hubIds) {
      repository.add(uid, FavoriteKind.hub, id).catchError((_) {});
    }
  }

  static Set<String> _idsFor(FavoritesState state, FavoriteKind kind) =>
      switch (kind) {
        FavoriteKind.product => state.productIds,
        FavoriteKind.store => state.storeIds,
        FavoriteKind.hub => state.hubIds,
      };

  static Set<String> _idsOf(List<FavoriteRef> refs, FavoriteKind kind) => {
    for (final r in refs)
      if (r.kind == kind) r.refId,
  };

  static bool _sameIds(Set<String> a, Set<String> b) =>
      a.length == b.length && a.containsAll(b);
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
