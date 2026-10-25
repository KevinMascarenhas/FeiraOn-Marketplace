import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/providers.dart';
import '../../../domain/models/listings.dart';
import '../../../utils/text_utils.dart';

/// Filtros rápidos da tela de categorias.
enum CategoryFilter {
  all('Todas'),
  popular('Populares'),
  fastDelivery('Entrega Rápida'),
  deals('Ofertas do Dia');

  const CategoryFilter(this.label);
  final String label;
}

class CategoriesState {
  const CategoriesState({this.query = '', this.filter = CategoryFilter.all});

  final String query;
  final CategoryFilter filter;
}

class CategoriesViewModel extends Notifier<CategoriesState> {
  @override
  CategoriesState build() => const CategoriesState();

  void search(String query) =>
      state = CategoriesState(query: query, filter: state.filter);

  void selectFilter(CategoryFilter filter) =>
      state = CategoriesState(query: state.query, filter: filter);
}

final categoriesViewModelProvider =
    NotifierProvider.autoDispose<CategoriesViewModel, CategoriesState>(
      CategoriesViewModel.new,
    );

/// Total de categorias (para o chip "Todas (9)").
final categoriesCountProvider = Provider.autoDispose<int>(
  (ref) => ref.watch(catalogRepositoryProvider).categories().length,
);

/// Categorias depois da busca e do filtro.
final visibleCategoriesProvider = Provider.autoDispose<List<CategorySummary>>((
  ref,
) {
  final state = ref.watch(categoriesViewModelProvider);
  final query = normalizeText(state.query);
  return ref.watch(catalogRepositoryProvider).categories().where((c) {
    final matchesFilter = switch (state.filter) {
      CategoryFilter.all => true,
      CategoryFilter.popular => c.isPopular,
      CategoryFilter.fastDelivery => c.fastDelivery,
      CategoryFilter.deals => c.hasDeals,
    };
    return matchesFilter &&
        (query.isEmpty || normalizeText(c.name).contains(query));
  }).toList();
});
