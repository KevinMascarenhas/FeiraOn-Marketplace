import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/providers.dart';
import '../../../domain/models/product.dart';
import '../../../utils/formatters.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/form_widgets.dart';
import '../../core/widgets/image_picking.dart';
import '../../core/widgets/net_image.dart';
import '../../core/widgets/ui_kit.dart';
import '../view_models/seller_view_models.dart';
import '../widgets/seller_gate.dart';

/// Adicionar produto (`/vendedor/produtos/novo`) ou editar
/// (`/vendedor/produtos/:id`).
class ProductFormScreen extends ConsumerWidget {
  const ProductFormScreen({this.productId, super.key});

  /// `null` = produto novo.
  final String? productId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final editing = productId != null;
    return Scaffold(
      backgroundColor: AppColors.surfacePage,
      appBar: AppTopBar(
        title: editing ? 'Editar produto' : 'Adicionar produto',
        showBack: true,
      ),
      body: SellerGate(
        builder: (context, store) {
          if (!editing) return const _ProductFormBody(product: null);
          final products = ref.watch(sellerProductsProvider);
          final list = products.value;
          if (list == null) {
            return const Center(child: CircularProgressIndicator());
          }
          Product? product;
          for (final p in list) {
            if (p.id == productId) product = p;
          }
          if (product == null) {
            return const EmptyState(
              icon: Icons.search_off,
              title: 'Produto não encontrado',
            );
          }
          return _ProductFormBody(key: ValueKey(product.id), product: product);
        },
      ),
    );
  }
}

class _ProductFormBody extends ConsumerStatefulWidget {
  const _ProductFormBody({required this.product, super.key});

  final Product? product;

  @override
  ConsumerState<_ProductFormBody> createState() => _ProductFormBodyState();
}

class _ProductFormBodyState extends ConsumerState<_ProductFormBody> {
  late final _name = TextEditingController(text: widget.product?.name);
  late final _description = TextEditingController(
    text: widget.product?.description,
  );
  late final _price = TextEditingController(
    text: widget.product == null
        ? ''
        : centsToInput(widget.product!.priceCents),
  );
  late final _stock = TextEditingController(
    text: widget.product?.stock.toString() ?? '',
  );
  final _sizes = TextEditingController();
  late String? _categoryId = widget.product?.categoryId;
  late ProductUnit _unit = widget.product?.unit ?? ProductUnit.unit;
  late bool _active = widget.product?.isActive ?? true;
  late final List<String> _photos = [...?widget.product?.imageUrls];
  final List<Uint8List> _newPhotos = [];
  final _photoUrl = TextEditingController();
  bool _showLinkField = false;

  @override
  void initState() {
    super.initState();
    final id = widget.product?.id;
    if (id != null) {
      final listing = ref.read(catalogRepositoryProvider).productById(id);
      _sizes.text = listing?.sizes.join(', ') ?? '';
    }
  }

  @override
  void dispose() {
    for (final c in [_name, _description, _price, _stock, _sizes, _photoUrl]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(productFormViewModelProvider);
    final categories = ref.watch(catalogRepositoryProvider).categories();
    final categoryIds = {for (final c in categories) c.id};

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              FormSection(
                title: 'Fotos',
                icon: Icons.photo_library_outlined,
                trailing: Text(
                  'A primeira é a capa',
                  style: AppText.bodySm.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                children: [
                  SizedBox(
                    height: 88,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        for (final (i, url) in _photos.indexed)
                          _PhotoThumb(
                            image: NetImage(url: url, width: 80, height: 80),
                            onRemove: () => setState(() => _photos.removeAt(i)),
                          ),
                        for (final (i, bytes) in _newPhotos.indexed)
                          _PhotoThumb(
                            image: Image.memory(
                              bytes,
                              width: 80,
                              height: 80,
                              fit: BoxFit.cover,
                            ),
                            onRemove: () =>
                                setState(() => _newPhotos.removeAt(i)),
                          ),
                        if (_photoCount < 5)
                          _AddPhotoButton(onTap: _pickPhoto),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (_showLinkField && _photoCount < 5)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: AppTextField(
                            label: 'Link da foto (https://...)',
                            controller: _photoUrl,
                            keyboardType: TextInputType.url,
                            textCapitalization: TextCapitalization.none,
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton.filledTonal(
                          tooltip: 'Adicionar link',
                          onPressed: _addLink,
                          icon: const Icon(Icons.add_link),
                        ),
                      ],
                    )
                  else
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: () => setState(() => _showLinkField = true),
                        icon: const Icon(Icons.link, size: 18),
                        label: const Text('Usar link de uma foto da internet'),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              FormSection(
                title: 'Informações',
                icon: Icons.inventory_2_outlined,
                children: [
                  AppTextField(label: 'Nome do produto', controller: _name),
                  AppTextField(
                    label: 'Descrição',
                    controller: _description,
                    maxLines: 4,
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: DropdownButtonFormField<String>(
                      initialValue: categoryIds.contains(_categoryId)
                          ? _categoryId
                          : null,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Categoria',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      items: [
                        for (final c in categories)
                          DropdownMenuItem(value: c.id, child: Text(c.name)),
                      ],
                      onChanged: (v) => setState(() => _categoryId = v),
                    ),
                  ),
                  AppTextField(
                    label: 'Tamanhos (opcional, separados por vírgula)',
                    hint: 'P, M, G  ou  38, 39, 40',
                    controller: _sizes,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              FormSection(
                title: 'Preço e estoque',
                icon: Icons.sell_outlined,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: AppTextField(
                          label: 'Preço',
                          prefixText: 'R\$ ',
                          controller: _price,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          inputFormatters: priceInputFormatters,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: DropdownButtonFormField<ProductUnit>(
                            initialValue: _unit,
                            decoration: const InputDecoration(
                              labelText: 'Vendido por',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                            items: [
                              for (final u in ProductUnit.values)
                                DropdownMenuItem(
                                  value: u,
                                  child: Text(u.label),
                                ),
                            ],
                            onChanged: (v) =>
                                setState(() => _unit = v ?? ProductUnit.unit),
                          ),
                        ),
                      ),
                    ],
                  ),
                  AppTextField(
                    label: 'Quantidade em estoque',
                    controller: _stock,
                    keyboardType: TextInputType.number,
                    inputFormatters: digitsInputFormatters,
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text('Visível na vitrine', style: AppText.labelLg),
                    subtitle: const Text('Desligue para pausar a venda'),
                    value: _active,
                    onChanged: (v) => setState(() => _active = v),
                  ),
                ],
              ),
              if (state.errorMessage != null) ...[
                const SizedBox(height: 12),
                FormErrorBanner(message: state.errorMessage!),
              ],
              const SizedBox(height: AppSpacing.lg),
            ],
          ),
        ),
        BottomActionBar(
          label: widget.product == null ? 'Publicar produto' : 'Salvar',
          icon: Icons.check,
          loading: state.isSaving,
          onPressed: _save,
        ),
      ],
    );
  }

  int get _photoCount => _photos.length + _newPhotos.length;

  Future<void> _pickPhoto() async {
    final bytes = await pickImageBytes(context);
    if (bytes != null) setState(() => _newPhotos.add(bytes));
  }

  void _addLink() {
    final url = _photoUrl.text.trim();
    if (!isValidImageUrl(url)) {
      showAppSnack(context, 'Link inválido: ele precisa começar com https://');
      return;
    }
    setState(() {
      _photos.add(url);
      _photoUrl.clear();
    });
  }

  Future<void> _save() async {
    final form = ProductForm(
      name: _name.text,
      description: _description.text,
      price: _price.text,
      stock: _stock.text,
      categoryId: _categoryId,
      unit: _unit,
      isActive: _active,
      sizes: _sizes.text,
      imageUrls: _photos,
      newImages: _newPhotos,
    );
    final ok = await ref
        .read(productFormViewModelProvider.notifier)
        .save(form, existing: widget.product);
    if (ok && mounted) {
      showAppSnack(
        context,
        widget.product == null ? 'Produto publicado!' : 'Produto atualizado.',
      );
      goBack(context);
    }
  }
}

class _PhotoThumb extends StatelessWidget {
  const _PhotoThumb({required this.image, required this.onRemove});

  final Widget image;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
            child: SizedBox(width: 80, height: 80, child: image),
          ),
          Positioned(
            top: 2,
            right: 2,
            child: InkWell(
              onTap: onRemove,
              child: Container(
                padding: const EdgeInsets.all(2),
                decoration: const BoxDecoration(
                  color: Colors.black54,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.close, size: 14, color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AddPhotoButton extends StatelessWidget {
  const _AddPhotoButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
      child: Container(
        width: 80,
        height: 80,
        decoration: BoxDecoration(
          color: AppColors.surfaceContainerLow,
          borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
          border: Border.all(color: AppColors.outlineVariant),
        ),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.add_a_photo_outlined, color: AppColors.primary),
            SizedBox(height: 4),
            Text('Foto', style: TextStyle(fontSize: 12)),
          ],
        ),
      ),
    );
  }
}
