import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/providers.dart';
import '../../../utils/formatters.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/district_picker.dart';
import '../../core/widgets/ui_kit.dart';
import '../view_models/search_view_model.dart';

/// Resultado da folha de filtros.
typedef SearchFiltersResult = ({SearchFilters filters, SearchSort sort});

/// Abre a folha "Filtros" e devolve o que foi aplicado (`null` = fechou).
Future<SearchFiltersResult?> showSearchFiltersSheet(
  BuildContext context, {
  required SearchState state,
}) => showModalBottomSheet<SearchFiltersResult>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  backgroundColor: AppColors.surfaceCard,
  builder: (context) => _SearchFiltersSheet(initial: state),
);

/// Folha de filtros da aba "Lojas" (botão ao lado da busca).
///
/// Só os filtros de loja: nota, avaliações, distância, bairro e
/// aberta/entrega/retirada. Sem ordenação (fica no botão "Relevância"),
/// sem categoria (chips da tela) e sem preço/produto.
/// [countStores] conta as lojas da tela com os filtros do rascunho.
Future<SearchFilters?> showStoreFiltersSheet(
  BuildContext context, {
  required SearchFilters filters,
  required int Function(SearchFilters filters) countStores,
}) async {
  final result = await showModalBottomSheet<SearchFiltersResult>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: AppColors.surfaceCard,
    builder: (context) => _SearchFiltersSheet(
      initial: SearchState(filters: filters, tab: SearchTab.stores),
      countStores: countStores,
    ),
  );
  return result?.filters;
}

class _SearchFiltersSheet extends ConsumerStatefulWidget {
  const _SearchFiltersSheet({required this.initial, this.countStores});

  final SearchState initial;

  /// Preenchido = folha da aba "Lojas" (ver [showStoreFiltersSheet]).
  final int Function(SearchFilters filters)? countStores;

  @override
  ConsumerState<_SearchFiltersSheet> createState() =>
      _SearchFiltersSheetState();
}

class _SearchFiltersSheetState extends ConsumerState<_SearchFiltersSheet> {
  // Rascunho: só vai para o ViewModel quando toca em "Ver resultados".
  late SearchFilters _filters = widget.initial.filters;
  late SearchSort _sort = widget.initial.sort;

  static const _ratingOptions = <double?>[null, 3, 4, 4.5];
  static const _reviewOptions = <int?>[null, 2, 3, 5];
  static const _distanceOptions = <double?>[null, 1, 2, 5, 10];

  SearchTab get _tab => widget.initial.tab;

  /// Folha da aba "Lojas": só filtros de loja.
  bool get _storesScreen => widget.countStores != null;

  void _update(SearchFilters filters) => setState(() => _filters = filters);

  @override
  Widget build(BuildContext context) {
    final catalog = ref.watch(catalogRepositoryProvider);
    final categories = catalog.categories();

    // Barra de preço em passos (ver PriceScale): precisa nos valores baixos
    // e com teto de pelo menos R$ 5.000.
    final scale = PriceScale.forCatalog(catalog.maxProductPriceCents());
    final lowIndex = scale.indexOfMin(_filters.minPriceCents);
    final highIndex = math.max(
      lowIndex,
      scale.indexOfMax(_filters.maxPriceCents),
    );
    String priceLabel(int index) => index >= scale.lastIndex
        ? '${formatPrice(scale.priceAt(index))}+'
        : formatPrice(scale.priceAt(index));

    final String resultLabel;
    if (_storesScreen) {
      final count = widget.countStores!(_filters);
      resultLabel = 'Ver $count ${count == 1 ? 'loja' : 'lojas'}';
    } else if (_tab == SearchTab.stores) {
      final count = filterStores(
        catalog,
        query: widget.initial.query,
        filters: _filters,
        sort: _sort,
      ).length;
      resultLabel = 'Ver $count ${count == 1 ? 'loja' : 'lojas'}';
    } else {
      final count = filterProducts(
        catalog,
        query: widget.initial.query,
        filters: _filters,
        sort: _sort,
      ).length;
      resultLabel = 'Ver $count ${count == 1 ? 'produto' : 'produtos'}';
    }

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (context, scrollController) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.margin,
              0,
              AppSpacing.sm,
              AppSpacing.xs,
            ),
            child: Row(
              children: [
                Expanded(child: Text('Filtros', style: AppText.headlineMd)),
                TextButton(
                  onPressed: _filters.isEmpty && _sort == SearchSort.relevance
                      ? null
                      : () => setState(() {
                          _filters = const SearchFilters();
                          _sort = SearchSort.relevance;
                        }),
                  child: const Text('Limpar tudo'),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.borderSubtle),
          Expanded(
            child: ListView(
              controller: scrollController,
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.margin,
                AppSpacing.md,
                AppSpacing.margin,
                AppSpacing.lg,
              ),
              children: [
                // Na aba "Lojas" a ordenação fica no botão "Relevância",
                // a categoria nos chips e preço não se aplica a loja.
                if (!_storesScreen) ...[
                  const _SectionTitle('Ordenar por'),
                  _ChipWrap(
                    children: [
                      for (final sort in SearchSort.optionsFor(_tab))
                        FilterChipButton(
                          label: sort.label,
                          selected: _sort == sort,
                          unselectedColor: AppColors.surfaceContainerLow,
                          onTap: () => setState(() => _sort = sort),
                        ),
                    ],
                  ),
                  const _SectionTitle('Categoria'),
                  _ChipWrap(
                    children: [
                      FilterChipButton(
                        label: 'Todas',
                        selected: _filters.categoryId == null,
                        unselectedColor: AppColors.surfaceContainerLow,
                        onTap: () =>
                            _update(_filters.copyWith(categoryId: () => null)),
                      ),
                      for (final category in categories)
                        FilterChipButton(
                          label: category.name,
                          selected: _filters.categoryId == category.id,
                          unselectedColor: AppColors.surfaceContainerLow,
                          onTap: () => _update(
                            _filters.copyWith(categoryId: () => category.id),
                          ),
                        ),
                    ],
                  ),
                  _SectionTitle(
                    'Faixa de preço',
                    note: _tab == SearchTab.stores ? 'vale para produtos' : null,
                  ),
                  Row(
                    children: [
                      Text(priceLabel(lowIndex), style: AppText.labelMd),
                      const Spacer(),
                      Text(priceLabel(highIndex), style: AppText.labelMd),
                    ],
                  ),
                  RangeSlider(
                    values: RangeValues(
                      lowIndex.toDouble(),
                      highIndex.toDouble(),
                    ),
                    max: scale.lastIndex.toDouble(),
                    divisions: scale.lastIndex,
                    activeColor: AppColors.primaryContainer,
                    inactiveColor: AppColors.surfaceContainer,
                    labels: RangeLabels(
                      priceLabel(lowIndex),
                      priceLabel(highIndex),
                    ),
                    onChanged: (range) => _update(
                      _filters.copyWith(
                        minPriceCents: () =>
                            scale.minCentsAt(range.start.round()),
                        maxPriceCents: () => scale.maxCentsAt(range.end.round()),
                      ),
                    ),
                  ),
                ],
                const _SectionTitle('Avaliação mínima'),
                _ChipWrap(
                  children: [
                    for (final rating in _ratingOptions)
                      FilterChipButton(
                        label: rating == null
                            ? 'Qualquer nota'
                            : '${_decimal(rating)}+',
                        icon: rating == null ? null : Icons.star_rounded,
                        selected: _filters.minRating == rating,
                        unselectedColor: AppColors.surfaceContainerLow,
                        onTap: () =>
                            _update(_filters.copyWith(minRating: () => rating)),
                      ),
                  ],
                ),
                const _SectionTitle('Quantidade de avaliações'),
                _ChipWrap(
                  children: [
                    for (final count in _reviewOptions)
                      FilterChipButton(
                        label: count == null
                            ? 'Qualquer'
                            : '$count ou mais avaliações',
                        selected: _filters.minReviews == count,
                        unselectedColor: AppColors.surfaceContainerLow,
                        onTap: () =>
                            _update(_filters.copyWith(minReviews: () => count)),
                      ),
                  ],
                ),
                const _SectionTitle('Distância da loja'),
                _ChipWrap(
                  children: [
                    for (final km in _distanceOptions)
                      FilterChipButton(
                        label: km == null
                            ? 'Qualquer distância'
                            : 'Até ${_decimal(km)} km',
                        icon: km == null ? null : Icons.near_me_outlined,
                        selected: _filters.maxDistanceKm == km,
                        unselectedColor: AppColors.surfaceContainerLow,
                        onTap: () =>
                            _update(_filters.copyWith(maxDistanceKm: () => km)),
                      ),
                  ],
                ),
                const _SectionTitle('Bairro'),
                // Lista oficial dos bairros de Feira (com busca) numa folha
                // própria; aqui ficam só os escolhidos (tocar tira).
                _ChipWrap(
                  children: [
                    for (final district in _filters.districts)
                      FilterChipButton(
                        label: district,
                        icon: Icons.location_on_outlined,
                        trailingIcon: Icons.close,
                        selected: true,
                        onTap: () => _update(
                          _filters.copyWith(
                            districts: {..._filters.districts}..remove(district),
                          ),
                        ),
                      ),
                    FilterChipButton(
                      label: _filters.districts.isEmpty
                          ? 'Todos os bairros'
                          : 'Escolher bairros',
                      icon: Icons.search,
                      trailingIcon: Icons.keyboard_arrow_down,
                      selected: false,
                      unselectedColor: AppColors.surfaceContainerLow,
                      onTap: () async {
                        final picked = await showDistrictPicker(
                          context,
                          selected: _filters.districts,
                        );
                        if (picked == null || !mounted) return;
                        _update(_filters.copyWith(districts: picked));
                      },
                    ),
                  ],
                ),
                const _SectionTitle('Loja'),
                _ChipWrap(
                  children: [
                    FilterChipButton(
                      label: 'Aberta agora',
                      icon: Icons.schedule,
                      selected: _filters.openNow,
                      unselectedColor: AppColors.surfaceContainerLow,
                      onTap: () => _update(
                        _filters.copyWith(openNow: !_filters.openNow),
                      ),
                    ),
                    FilterChipButton(
                      label: 'Faz entrega',
                      icon: Icons.two_wheeler,
                      selected: _filters.delivery,
                      unselectedColor: AppColors.surfaceContainerLow,
                      onTap: () => _update(
                        _filters.copyWith(delivery: !_filters.delivery),
                      ),
                    ),
                    FilterChipButton(
                      label: 'Retirada na loja',
                      icon: Icons.storefront_outlined,
                      selected: _filters.pickup,
                      unselectedColor: AppColors.surfaceContainerLow,
                      onTap: () =>
                          _update(_filters.copyWith(pickup: !_filters.pickup)),
                    ),
                  ],
                ),
                if (!_storesScreen) ...[
                  _SectionTitle(
                    'Produto',
                    note: _tab == SearchTab.stores ? 'vale para produtos' : null,
                  ),
                  _ChipWrap(
                    children: [
                      FilterChipButton(
                        label: 'Com desconto',
                        icon: Icons.local_offer_outlined,
                        selected: _filters.onlyDiscount,
                        unselectedColor: AppColors.surfaceContainerLow,
                        onTap: () => _update(
                          _filters.copyWith(onlyDiscount: !_filters.onlyDiscount),
                        ),
                      ),
                      FilterChipButton(
                        label: 'Em estoque',
                        icon: Icons.inventory_2_outlined,
                        selected: _filters.onlyInStock,
                        unselectedColor: AppColors.surfaceContainerLow,
                        onTap: () => _update(
                          _filters.copyWith(onlyInStock: !_filters.onlyInStock),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.margin,
                AppSpacing.sm,
                AppSpacing.margin,
                AppSpacing.sm,
              ),
              decoration: const BoxDecoration(
                color: AppColors.surfaceCard,
                border: Border(top: BorderSide(color: AppColors.borderSubtle)),
              ),
              child: PillButton(
                label: resultLabel,
                height: 48,
                radius: AppSpacing.radiusMd,
                style: AppText.labelLg,
                onPressed: () => Navigator.pop<SearchFiltersResult>(context, (
                  filters: _filters,
                  sort: _sort,
                )),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 4.5 -> "4,5" | 4.0 -> "4".
  static String _decimal(double value) => value == value.roundToDouble()
      ? value.toStringAsFixed(0)
      : value.toStringAsFixed(1).replaceAll('.', ',');
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title, {this.note});

  final String title;
  final String? note;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md, bottom: AppSpacing.sm),
      child: Row(
        children: [
          Text(title, style: AppText.headlineSm.copyWith(fontSize: 16)),
          if (note != null) ...[
            const SizedBox(width: AppSpacing.sm),
            Text(
              '($note)',
              style: AppText.bodySm.copyWith(color: AppColors.textSecondary),
            ),
          ],
        ],
      ),
    );
  }
}

class _ChipWrap extends StatelessWidget {
  const _ChipWrap({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) =>
      Wrap(spacing: AppSpacing.sm, runSpacing: AppSpacing.sm, children: children);
}
