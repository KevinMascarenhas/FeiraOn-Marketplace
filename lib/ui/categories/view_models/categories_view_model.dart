import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/providers.dart';
import '../../../domain/models/listings.dart';
import '../../../utils/text_utils.dart';

class CategoriesState {
  const CategoriesState({this.query = ''});

  final String query;
}

class CategoriesViewModel extends Notifier<CategoriesState> {
  @override
  CategoriesState build() => const CategoriesState();

  void search(String query) => state = CategoriesState(query: query);
}

final categoriesViewModelProvider =
    NotifierProvider.autoDispose<CategoriesViewModel, CategoriesState>(
      CategoriesViewModel.new,
    );

/// Categorias depois da busca por nome.
final visibleCategoriesProvider = Provider.autoDispose<List<CategorySummary>>((
  ref,
) {
  final query = normalizeText(ref.watch(categoriesViewModelProvider).query);
  return ref
      .watch(catalogRepositoryProvider)
      .categories()
      .where((c) => query.isEmpty || normalizeText(c.name).contains(query))
      .toList();
});
