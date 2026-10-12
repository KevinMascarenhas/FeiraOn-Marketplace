import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/providers.dart';
import '../../../domain/models/product.dart';

/// Estado da busca: o texto digitado.
class SearchViewModel extends Notifier<String> {
  @override
  String build() => '';

  void updateQuery(String query) => state = query;
}

final searchViewModelProvider =
    NotifierProvider.autoDispose<SearchViewModel, String>(SearchViewModel.new);

final searchResultsProvider = StreamProvider.autoDispose<List<Product>>((ref) {
  final query = ref.watch(searchViewModelProvider);
  if (query.trim().length < 2) return Stream.value(const []);
  return ref.watch(productRepositoryProvider).search(query);
});
