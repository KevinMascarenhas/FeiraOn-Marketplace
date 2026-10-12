import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/widgets/async_value_view.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/product_card.dart';
import '../view_models/search_view_model.dart';

class SearchScreen extends ConsumerWidget {
  const SearchScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final query = ref.watch(searchViewModelProvider);
    final results = ref.watch(searchResultsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Buscar')),
      body: Column(
        children: [
          Padding(
            padding: AppSpacing.screenPadding,
            child: TextField(
              autofocus: false,
              textInputAction: TextInputAction.search,
              decoration: const InputDecoration(
                hintText: 'Frutas, queijo, artesanato...',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged:
                  ref.read(searchViewModelProvider.notifier).updateQuery,
            ),
          ),
          Expanded(
            child: query.trim().length < 2
                ? const EmptyState(
                    icon: Icons.search,
                    title: 'O que você procura hoje?',
                    message: 'Digite pelo menos 2 letras.',
                  )
                : AsyncValueView(
                    value: results,
                    data: (list) => list.isEmpty
                        ? const EmptyState(
                            icon: Icons.search_off,
                            title: 'Nada encontrado',
                          )
                        : ProductGrid(products: list),
                  ),
          ),
        ],
      ),
    );
  }
}
