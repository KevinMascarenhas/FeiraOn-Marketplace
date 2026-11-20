import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../domain/models/offer.dart';
import '../../../domain/models/product.dart';
import '../../../routing/routes.dart';
import '../../../utils/formatters.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/form_widgets.dart';
import '../../core/widgets/net_image.dart';
import '../../core/widgets/ui_kit.dart';
import '../view_models/seller_view_models.dart';
import '../widgets/seller_gate.dart';

/// Ofertas da loja (`/vendedor/ofertas`).
class SellerOffersScreen extends ConsumerWidget {
  const SellerOffersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: AppColors.surfacePage,
      appBar: const AppTopBar(title: 'Ofertas', showBack: true),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(Routes.sellerOfferNew),
        backgroundColor: AppColors.primaryContainer,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.local_offer_outlined),
        label: const Text('Nova oferta'),
      ),
      body: SellerGate(
        builder: (context, store) {
          final offers = ref.watch(sellerOffersProvider);
          final list = offers.value ?? const <Offer>[];
          if (offers.isLoading && list.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }
          if (list.isEmpty) {
            return EmptyState(
              icon: Icons.local_offer_outlined,
              title: 'Nenhuma oferta criada',
              message:
                  'Ofertas aparecem em "Ofertas perto de você" na Home e com '
                  'o preço riscado nos cards.',
              actionLabel: 'Criar oferta',
              onAction: () => context.push(Routes.sellerOfferNew),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            itemCount: list.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, i) => _OfferTile(offer: list[i]),
          );
        },
      ),
    );
  }
}

class _OfferTile extends ConsumerWidget {
  const _OfferTile({required this.offer});

  final Offer offer;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = DateTime.now();
    final valid = offer.isValidAt(now);
    final (label, bg, fg) = valid
        ? (
            'No ar',
            AppColors.secondaryContainer,
            AppColors.onSecondaryContainer,
          )
        : !offer.isActive
        ? (
            'Pausada',
            AppColors.surfaceContainerHighest,
            AppColors.onSurfaceVariant,
          )
        : now.isBefore(offer.startsAt)
        ? ('Agendada', AppColors.tertiaryFixed, AppColors.onTertiaryFixed)
        : ('Encerrada', AppColors.errorContainer, AppColors.error);

    return AppCard(
      onTap: () => context.push(Routes.sellerOffer(offer.id)),
      child: Row(
        children: [
          NetImage(
            url: offer.imageUrl,
            width: 56,
            height: 56,
            radius: AppSpacing.radiusSm,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  offer.productName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.labelLg,
                ),
                Text(
                  offer.title,
                  style: AppText.bodySm.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Text(
                      formatPrice(offer.offerPriceCents),
                      style: AppText.labelMd.copyWith(color: AppColors.primary),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      formatPrice(offer.originalPriceCents),
                      style: AppText.bodySm.copyWith(
                        color: AppColors.textSecondary,
                        decoration: TextDecoration.lineThrough,
                      ),
                    ),
                    const SizedBox(width: 6),
                    DiscountBadge(label: '-${offer.discountPercent}%'),
                  ],
                ),
                Text(
                  'Até ${formatDate(offer.endsAt)}',
                  style: AppText.bodySm.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Pill(label: label, background: bg, foreground: fg),
        ],
      ),
    );
  }
}

/// Nova oferta (`/vendedor/ofertas/nova?produto=`) ou edição
/// (`/vendedor/ofertas/:id`).
class OfferFormScreen extends ConsumerWidget {
  const OfferFormScreen({this.offerId, this.productId, super.key});

  final String? offerId;

  /// Produto já escolhido (atalho de "Meus produtos").
  final String? productId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final editing = offerId != null;
    return Scaffold(
      backgroundColor: AppColors.surfacePage,
      appBar: AppTopBar(
        title: editing ? 'Editar oferta' : 'Nova oferta',
        showBack: true,
      ),
      body: SellerGate(
        builder: (context, store) {
          final products = ref.watch(sellerProductsProvider).value;
          if (products == null) {
            return const Center(child: CircularProgressIndicator());
          }
          if (products.isEmpty) {
            return EmptyState(
              icon: Icons.inventory_2_outlined,
              title: 'Cadastre um produto primeiro',
              actionLabel: 'Adicionar produto',
              onAction: () => context.pushReplacement(Routes.sellerProductNew),
            );
          }
          if (!editing) {
            return _OfferFormBody(
              products: products,
              offer: null,
              productId: productId,
            );
          }
          final offers = ref.watch(sellerOffersProvider).value;
          if (offers == null) {
            return const Center(child: CircularProgressIndicator());
          }
          Offer? offer;
          for (final o in offers) {
            if (o.id == offerId) offer = o;
          }
          if (offer == null) {
            return const EmptyState(
              icon: Icons.search_off,
              title: 'Oferta não encontrada',
            );
          }
          return _OfferFormBody(
            key: ValueKey(offer.id),
            products: products,
            offer: offer,
            productId: offer.productId,
          );
        },
      ),
    );
  }
}

class _OfferFormBody extends ConsumerStatefulWidget {
  const _OfferFormBody({
    required this.products,
    required this.offer,
    required this.productId,
    super.key,
  });

  final List<Product> products;
  final Offer? offer;
  final String? productId;

  @override
  ConsumerState<_OfferFormBody> createState() => _OfferFormBodyState();
}

class _OfferFormBodyState extends ConsumerState<_OfferFormBody> {
  late String? _productId = widget.productId;
  late final _title = TextEditingController(
    text: widget.offer?.title ?? 'Oferta da semana',
  );
  late final _description = TextEditingController(
    text: widget.offer?.description,
  );
  late final _price = TextEditingController(
    text: widget.offer == null
        ? ''
        : centsToInput(widget.offer!.offerPriceCents),
  );
  late DateTime _startsAt = widget.offer?.startsAt ?? _today();
  late DateTime _endsAt =
      widget.offer?.endsAt ?? _today().add(const Duration(days: 8));
  late bool _active = widget.offer?.isActive ?? true;

  static DateTime _today() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _price.dispose();
    super.dispose();
  }

  Product? get _product {
    for (final p in widget.products) {
      if (p.id == _productId) return p;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(offerFormViewModelProvider);
    final product = _product;
    final editing = widget.offer != null;

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              FormSection(
                title: 'Produto',
                icon: Icons.inventory_2_outlined,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: product?.id,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Produto em oferta',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    items: [
                      for (final p in widget.products)
                        DropdownMenuItem(
                          value: p.id,
                          child: Text(
                            '${p.name} — ${formatPrice(p.priceCents)}',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: editing
                        ? null
                        : (v) => setState(() => _productId = v),
                  ),
                  if (product != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Preço normal: ${formatPrice(product.priceCents)}',
                      style: AppText.bodySm.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 12),
              FormSection(
                title: 'Oferta',
                icon: Icons.local_offer_outlined,
                children: [
                  AppTextField(label: 'Título', controller: _title),
                  AppTextField(
                    label: 'Condições (opcional)',
                    controller: _description,
                    maxLines: 2,
                  ),
                  AppTextField(
                    label: 'Preço da oferta',
                    prefixText: 'R\$ ',
                    controller: _price,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: priceInputFormatters,
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: _DateField(
                          label: 'Começa em',
                          date: _startsAt,
                          onChanged: (d) => setState(() => _startsAt = d),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _DateField(
                          label: 'Termina em',
                          date: _endsAt,
                          onChanged: (d) => setState(() => _endsAt = d),
                        ),
                      ),
                    ],
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text('Oferta ativa', style: AppText.labelLg),
                    subtitle: const Text('Desligue para pausar'),
                    value: _active,
                    onChanged: (v) => setState(() => _active = v),
                  ),
                ],
              ),
              if (state.errorMessage != null) ...[
                const SizedBox(height: 12),
                FormErrorBanner(message: state.errorMessage!),
              ],
              if (editing) ...[
                const SizedBox(height: 12),
                TextButton.icon(
                  onPressed: _delete,
                  style: TextButton.styleFrom(foregroundColor: AppColors.error),
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Excluir oferta'),
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
            ],
          ),
        ),
        BottomActionBar(
          label: editing ? 'Salvar oferta' : 'Publicar oferta',
          icon: Icons.check,
          loading: state.isSaving,
          onPressed: _save,
        ),
      ],
    );
  }

  Future<void> _save() async {
    // A oferta vale até o fim do dia escolhido.
    final ends = DateTime(_endsAt.year, _endsAt.month, _endsAt.day, 23, 59);
    final form = OfferForm(
      productId: _productId,
      title: _title.text,
      description: _description.text,
      offerPrice: _price.text,
      startsAt: _startsAt,
      endsAt: ends,
      isActive: _active,
    );
    final ok = await ref
        .read(offerFormViewModelProvider.notifier)
        .save(form, existing: widget.offer);
    if (ok && mounted) {
      showAppSnack(context, 'Oferta salva.');
      goBack(context);
    }
  }

  Future<void> _delete() async {
    final offer = widget.offer;
    if (offer == null) return;
    final error = await ref
        .read(offerFormViewModelProvider.notifier)
        .delete(offer);
    if (!mounted) return;
    showAppSnack(context, error ?? 'Oferta excluída.');
    if (error == null) goBack(context);
  }
}

class _DateField extends StatelessWidget {
  const _DateField({
    required this.label,
    required this.date,
    required this.onChanged,
  });

  final String label;
  final DateTime date;
  final ValueChanged<DateTime> onChanged;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () async {
        final now = DateTime.now();
        final picked = await showDatePicker(
          context: context,
          initialDate: date,
          firstDate: DateTime(now.year - 1),
          lastDate: DateTime(now.year + 2),
        );
        if (picked != null) onChanged(picked);
      },
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
          isDense: true,
          suffixIcon: const Icon(Icons.calendar_today, size: 18),
        ),
        child: Text(formatDate(date), style: AppText.bodyMd),
      ),
    );
  }
}
