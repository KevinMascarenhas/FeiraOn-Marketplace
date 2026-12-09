import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/providers.dart';
import '../../../domain/models/listings.dart';

/// Departamentos da tela "Categorias", na ordem definida no banco.
///
/// A barra de pesquisa da tela não filtra esta lista: ela abre a busca
/// geral (produtos e lojas), igual à barra da Início.
final visibleCategoriesProvider = Provider.autoDispose<List<CategorySummary>>(
  (ref) => ref.watch(catalogRepositoryProvider).categories(),
);
