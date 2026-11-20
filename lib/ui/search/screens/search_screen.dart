import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../data/providers.dart';
import '../../../domain/models/listings.dart';
import '../../../routing/routes.dart';
import '../../../utils/formatters.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/app_icons.dart';
import '../../core/widgets/external_links.dart';
import '../../core/widgets/listing_actions.dart';
import '../../core/widgets/net_image.dart';
import '../../core/widgets/ui_kit.dart';
import '../../favorites/view_models/favorites_view_model.dart';
import '../view_models/search_view_model.dart';

/// Protótipo: "Busca e Resultados — FeiraOn" (rota `/buscar`).
class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({this.initialQuery = '', this.categoryId, super.key});

  final String initialQuery;
  final String? categoryId;

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  late final SearchArgs _args = (
    query: widget.initialQuery,
    categoryId: widget.categoryId,
  );
  late final _controller = TextEditingController(text: widget.initialQuery);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(searchViewModelProvider(_args));
    final viewModel = ref.read(searchViewModelProvider(_args).notifier);
    final results = ref.watch(searchResultsProvider(_args));
    final category = state.categoryId == null
        ? null
        : ref.watch(catalogRepositoryProvider).categoryById(state.categoryId!);

    return Scaffold(
      appBar: const AppTopBar(
        title: 'Buscar',
        showBack: true,
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: AppSpacing.xl),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.margin,
              AppSpacing.sm,
              AppSpacing.margin,
              AppSpacing.sm,
            ),
            child: SearchBox(
              hint: 'Buscar produtos, lojas ou bairros...',
              controller: _controller,
              autofocus:
                  widget.initialQuery.isEmpty && widget.categoryId == null,
              fillColor: AppColors.surfaceContainerLow,
              onChanged: viewModel.updateQuery,
              onClear: () {
                _controller.clear();
                viewModel.updateQuery('');
              },
            ),
          ),
          HorizontalList(
            children: [
              _FilterButton(
                label: 'Filtros',
                icon: Icons.tune,
                showDot: state.hasFilters,
                onTap: () => _openCategoryPicker(viewModel, state.categoryId),
              ),
              if (category != null)
                FilterChipButton(
                  label: category.name,
                  selected: true,
                  trailingIcon: Icons.close,
                  onTap: () => viewModel.selectCategory(null),
                )
              else
                FilterChipButton(
                  label: 'Categoria',
                  selected: false,
                  trailingIcon: Icons.keyboard_arrow_down,
                  onTap: () => _openCategoryPicker(viewModel, null),
                ),
              FilterChipButton(
                label: 'Até R\$ 250',
                selected: state.underMaxPrice,
                onTap: viewModel.toggleMaxPrice,
              ),
              FilterChipButton(
                label: '< 5km',
                icon: Icons.near_me_outlined,
                selected: state.nearOnly,
                onTap: viewModel.toggleNearOnly,
              ),
              FilterChipButton(
                label: state.sort.label,
                selected: false,
                trailingIcon: Icons.keyboard_arrow_down,
                onTap: viewModel.cycleSort,
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.margin,
              AppSpacing.md,
              AppSpacing.margin,
              AppSpacing.sm,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.location_on_outlined,
                            size: 16,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              _neighborhoodsLabel(ref),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.labelSm.copyWith(
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      Text(
                        _resultsLabel(results.length),
                        style: AppText.headlineSm,
                      ),
                    ],
                  ),
                ),
                _ViewToggle(
                  icon: Icons.view_agenda_outlined,
                  selected: !state.grid,
                  tooltip: 'Ver em lista',
                  onTap: () => viewModel.setGrid(false),
                ),
                const SizedBox(width: 4),
                _ViewToggle(
                  icon: Icons.grid_view,
                  selected: state.grid,
                  tooltip: 'Ver em grade',
                  onTap: () => viewModel.setGrid(true),
                ),
              ],
            ),
          ),
          Padding(
            padding: AppSpacing.horizontal,
            child: results.isEmpty
                ? _NoResults(
                    onClear: state.hasFilters ? viewModel.clearFilters : null,
                  )
                : state.grid
                ? GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: results.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 12,
                          mainAxisExtent: 236,
                        ),
                    itemBuilder: (_, i) => _GridCard(listing: results[i]),
                  )
                : Column(
                    children: [
                      for (var i = 0; i < results.length; i++) ...[
                        if (i > 0) const SizedBox(height: AppSpacing.md),
                        _ResultCard(listing: results[i]),
                      ],
                    ],
                  ),
          ),
          const SizedBox(height: AppSpacing.lg),
          const Padding(padding: AppSpacing.horizontal, child: _HelpCard()),
        ],
      ),
    );
  }

  String _resultsLabel(int count) => switch (count) {
    0 => 'Nenhum produto encontrado',
    1 => '1 produto encontrado',
    _ => '$count produtos encontrados',
  };

  Future<void> _openCategoryPicker(
    SearchViewModel viewModel,
    String? current,
  ) async {
    final categories = ref.read(catalogRepositoryProvider).categories();
    final picked = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text('Filtrar por categoria', style: AppText.headlineSm),
            ),
            ListTile(
              leading: const Icon(Icons.grid_view),
              title: const Text('Todas as categorias'),
              trailing: current == null ? const Icon(Icons.check) : null,
              onTap: () => Navigator.pop(context, ''),
            ),
            for (final category in categories)
              ListTile(
                leading: Icon(appIcon(category.icon)),
                title: Text(category.name),
                trailing: current == category.id
                    ? const Icon(Icons.check, color: AppColors.primary)
                    : null,
                onTap: () => Navigator.pop(context, category.id),
              ),
          ],
        ),
      ),
    );
    if (picked == null) return; // fechou sem escolher
    viewModel.selectCategory(picked.isEmpty ? null : picked);
  }
}

class _FilterButton extends StatelessWidget {
  const _FilterButton({
    required this.label,
    required this.icon,
    required this.showDot,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool showDot;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      radius: 999,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      onTap: onTap,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: AppColors.primary),
          const SizedBox(width: 6),
          Text(label, style: AppText.labelMd),
          if (showDot) ...[
            const SizedBox(width: 6),
            Container(
              width: 8,
              height: 8,
              decoration: const BoxDecoration(
                color: AppColors.primaryContainer,
                shape: BoxShape.circle,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ViewToggle extends StatelessWidget {
  const _ViewToggle({
    required this.icon,
    required this.selected,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final bool selected;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: selected ? AppColors.surfaceContainer : Colors.transparent,
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
          onTap: onTap,
          child: SizedBox(
            width: 32,
            height: 32,
            child: Icon(
              icon,
              size: 20,
              color: selected ? AppColors.primary : AppColors.outline,
            ),
          ),
        ),
      ),
    );
  }
}

class _ResultCard extends ConsumerWidget {
  const _ResultCard({required this.listing});

  final ProductListing listing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isFavorite = ref.watch(
      favoritesViewModelProvider.select((f) => f.isProduct(listing.id)),
    );
    final store = ref
        .watch(catalogRepositoryProvider)
        .storeById(listing.storeId);
    final note = listing.searchNote;
    final noteColors = toneColors(note?.tone ?? NoteTone.neutral);
    void open() => context.push(Routes.product(listing.id));

    return AppCard(
      padding: EdgeInsets.zero,
      onTap: open,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(AppSpacing.sm),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 112,
                  height: 112,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      NetImage(
                        url: listing.thumbUrl,
                        radius: AppSpacing.radiusSm,
                      ),
                      if (listing.discountPercent != null)
                        Positioned(
                          top: 6,
                          left: 6,
                          child: Pill(
                            label: '-${listing.discountPercent}%',
                            background: AppColors.error,
                            foreground: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  listing.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppText.headlineSm,
                                ),
                                const SizedBox(height: 2),
                                RatingLabel(
                                  rating: listing.rating,
                                  count: listing.reviewCount,
                                  starColor: AppColors.tertiaryContainer,
                                ),
                              ],
                            ),
                          ),
                          FavoriteButton(
                            isFavorite: isFavorite,
                            background: Colors.transparent,
                            inactiveColor: AppColors.outline,
                            shadow: const [],
                            onPressed: () =>
                                toggleFavoriteProduct(context, ref, listing),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(
                            Icons.store_outlined,
                            size: 14,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              listing.product.storeName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.labelMd.copyWith(
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                          ),
                          if (store != null) ...[
                            Text(
                              '  •  ',
                              style: AppText.bodySm.copyWith(
                                color: AppColors.outline,
                              ),
                            ),
                            Text(
                              store.distanceLabel,
                              style: AppText.bodySm.copyWith(
                                color: AppColors.outline,
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.end,
                        spacing: AppSpacing.sm,
                        children: [
                          Text(
                            formatPrice(listing.priceCents),
                            style: AppText.headlineMd.copyWith(
                              color: listing.hasDiscount
                                  ? AppColors.primary
                                  : AppColors.onSurface,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (listing.hasDiscount)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 3),
                              child: Text(
                                formatPrice(listing.oldPriceCents!),
                                style: AppText.bodySm.copyWith(
                                  color: AppColors.outline,
                                  decoration: TextDecoration.lineThrough,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (note != null)
            Container(
              color: noteColors.bg,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              child: Row(
                children: [
                  Icon(appIcon(note.icon), size: 16, color: noteColors.fg),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      note.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.labelSm.copyWith(color: noteColors.fg),
                    ),
                  ),
                  if (note.trailing != null)
                    Text(
                      note.trailing!,
                      style: AppText.labelSm.copyWith(
                        color: note.tone == NoteTone.neutral
                            ? AppColors.primary
                            : AppColors.outline,
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _GridCard extends ConsumerWidget {
  const _GridCard({required this.listing});

  final ProductListing listing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isFavorite = ref.watch(
      favoritesViewModelProvider.select((f) => f.isProduct(listing.id)),
    );
    return AppCard(
      padding: EdgeInsets.zero,
      onTap: () => context.push(Routes.product(listing.id)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 132,
            child: Stack(
              fit: StackFit.expand,
              children: [
                NetImage(url: listing.thumbUrl),
                if (listing.discountPercent != null)
                  Positioned(
                    top: 6,
                    left: 6,
                    child: DiscountBadge(label: '-${listing.discountPercent}%'),
                  ),
                Positioned(
                  top: 6,
                  right: 6,
                  child: FavoriteButton(
                    isFavorite: isFavorite,
                    onPressed: () =>
                        toggleFavoriteProduct(context, ref, listing),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  listing.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.labelLg,
                ),
                const SizedBox(height: 2),
                Text(
                  listing.product.storeName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.bodySm.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  formatPrice(listing.priceCents),
                  style: AppText.headlineSm.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NoResults extends StatelessWidget {
  const _NoResults({this.onClear});

  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: Column(
        children: [
          const Icon(Icons.search_off, size: 48, color: AppColors.outline),
          const SizedBox(height: AppSpacing.sm),
          Text('Nada por aqui', style: AppText.headlineSm),
          const SizedBox(height: 4),
          Text(
            'Tente outro termo ou tire alguns filtros.',
            textAlign: TextAlign.center,
            style: AppText.bodyMd.copyWith(color: AppColors.textSecondary),
          ),
          if (onClear != null) ...[
            const SizedBox(height: AppSpacing.md),
            PillButton(
              label: 'Limpar filtros',
              expand: false,
              onPressed: onClear,
            ),
          ],
        ],
      ),
    );
  }
}

/// Bairros com mais lojas no app (ex.: "CENTRO • KALILÂNDIA").
String _neighborhoodsLabel(WidgetRef ref) {
  final counts = <String, int>{};
  for (final s in ref.watch(catalogRepositoryProvider).allStores()) {
    counts.update(s.neighborhood, (n) => n + 1, ifAbsent: () => 1);
  }
  final top = counts.keys.toList()
    ..sort((a, b) => counts[b]!.compareTo(counts[a]!));
  return top.isEmpty
      ? 'FEIRA DE SANTANA'
      : top.take(3).join(' • ').toUpperCase();
}

class _HelpCard extends ConsumerWidget {
  const _HelpCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hubs = ref.watch(catalogRepositoryProvider).hubs();
    return AppCard(
      color: AppColors.surfaceContainerLow,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: const BoxDecoration(
              color: AppColors.secondaryContainer,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.forum_outlined,
              color: AppColors.onSecondaryContainer,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Não encontrou o modelo?', style: AppText.headlineSm),
                const SizedBox(height: 4),
                Text(
                  'Fale com o time FeiraOn pelo WhatsApp que a gente ajuda '
                  'a achar uma loja que tenha.',
                  style: AppText.bodySm.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  children: [
                    PillButton(
                      label: 'Chamar no WhatsApp',
                      icon: Icons.chat_outlined,
                      expand: false,
                      height: 36,
                      onPressed: () => openSupport(context, ref),
                    ),
                    if (hubs.isNotEmpty)
                      PillButton(
                      label: 'Explorar ${hubs.first.shortName}',
                      expand: false,
                      height: 36,
                      background: Colors.transparent,
                      foreground: AppColors.onSurfaceVariant,
                      shadow: const [],
                      onPressed: () => context.push(Routes.hub(hubs.first.id)),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
