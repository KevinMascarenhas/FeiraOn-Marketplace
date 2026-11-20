import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../data/providers.dart';
import '../../../domain/models/store.dart';
import '../../../routing/routes.dart';
import '../../../utils/formatters.dart';
import '../../auth/widgets/verify_email_panel.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/form_widgets.dart';
import '../../core/widgets/ui_kit.dart';
import '../view_models/seller_view_models.dart';
import '../widgets/seller_gate.dart';

/// "Quero vender no FeiraOn" (`/vendedor/cadastro`): cria a loja e
/// transforma o cliente em lojista.
class SellerSignupScreen extends ConsumerWidget {
  const SellerSignupScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider).value;
    // Quem já é lojista vai direto para o painel.
    if (user != null && user.isSeller && user.storeId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) context.go(Routes.seller);
      });
    }
    return Scaffold(
      backgroundColor: AppColors.surfacePage,
      appBar: const AppTopBar(title: 'Cadastrar minha loja', showBack: true),
      body: const VerifiedEmailGate(
        reason: 'Para cadastrar sua loja, confirme seu e-mail.',
        child: _StoreFormBody(existing: null),
      ),
    );
  }
}

/// Dados da loja (`/vendedor/loja`), no painel do lojista.
class StoreSettingsScreen extends StatelessWidget {
  const StoreSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surfacePage,
      appBar: const AppTopBar(title: 'Dados da loja', showBack: true),
      body: SellerGate(
        builder: (context, store) =>
            _StoreFormBody(key: ValueKey(store.id), existing: store),
      ),
    );
  }
}

class _StoreFormBody extends ConsumerStatefulWidget {
  const _StoreFormBody({required this.existing, super.key});

  final Store? existing;

  @override
  ConsumerState<_StoreFormBody> createState() => _StoreFormBodyState();
}

class _StoreFormBodyState extends ConsumerState<_StoreFormBody> {
  late final Store? _store = widget.existing;
  late final _name = TextEditingController(text: _store?.name);
  final _segment = TextEditingController();
  late final _description = TextEditingController(text: _store?.description);
  late final _whatsapp = TextEditingController(text: _store?.whatsapp);
  late final _street = TextEditingController(text: _store?.address?.street);
  late final _number = TextEditingController(text: _store?.address?.number);
  late final _neighborhood = TextEditingController(
    text: _store?.address?.neighborhood,
  );
  late final _fee = TextEditingController(
    text: widget.existing == null
        ? ''
        : centsToInput(widget.existing!.deliveryFeeCents),
  );
  late final _minOrder = TextEditingController(
    text: (widget.existing?.minOrderCents ?? 0) == 0
        ? ''
        : centsToInput(widget.existing!.minOrderCents),
  );
  late final Set<String> _categories = {...?_store?.categoryIds};
  late bool _delivery = _store?.offersDelivery ?? true;
  late bool _pickup = _store?.offersPickup ?? true;
  late bool _open = _store?.isOpen ?? true;
  bool _segmentFilled = false;

  @override
  void dispose() {
    for (final c in [
      _name,
      _segment,
      _description,
      _whatsapp,
      _street,
      _number,
      _neighborhood,
      _fee,
      _minOrder,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(storeFormViewModelProvider);
    final categories = ref.watch(catalogRepositoryProvider).categories();
    if (_store != null && !_segmentFilled) {
      final raw = ref.watch(sellerStoreRawProvider).value;
      if (raw != null) {
        _segmentFilled = true;
        _segment.text = raw['segment'] as String? ?? '';
      }
    }

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              if (_store == null) ...[
                const _Intro(),
                const SizedBox(height: 12),
              ],
              FormSection(
                title: 'Sua loja',
                icon: Icons.storefront_outlined,
                children: [
                  AppTextField(
                    label: 'Nome da loja ou barraca',
                    controller: _name,
                    textCapitalization: TextCapitalization.words,
                  ),
                  AppTextField(
                    label: 'O que você vende?',
                    hint: 'Ex.: Hortifruti e temperos',
                    controller: _segment,
                  ),
                  AppTextField(
                    label: 'Sobre a loja (opcional)',
                    controller: _description,
                    maxLines: 3,
                  ),
                  AppTextField(
                    label: 'WhatsApp da loja (opcional)',
                    hint: '(75) 99999-9999',
                    controller: _whatsapp,
                    keyboardType: TextInputType.phone,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              FormSection(
                title: 'Categorias',
                icon: Icons.category_outlined,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final c in categories)
                        FilterChip(
                          label: Text(c.name),
                          selected: _categories.contains(c.id),
                          onSelected: (v) => setState(
                            () => v
                                ? _categories.add(c.id)
                                : _categories.remove(c.id),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              FormSection(
                title: 'Endereço da loja',
                icon: Icons.location_on_outlined,
                children: [
                  AppTextField(
                    label: 'Rua / Avenida / Feira',
                    controller: _street,
                    textCapitalization: TextCapitalization.words,
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: AppTextField(
                          label: 'Número / Box',
                          controller: _number,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: AppTextField(
                          label: 'Bairro',
                          controller: _neighborhood,
                          textCapitalization: TextCapitalization.words,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              FormSection(
                title: 'Entrega e retirada',
                icon: Icons.local_shipping_outlined,
                children: [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text('Faço entregas', style: AppText.labelLg),
                    value: _delivery,
                    onChanged: (v) => setState(() => _delivery = v),
                  ),
                  if (_delivery)
                    AppTextField(
                      label: 'Taxa de entrega',
                      prefixText: 'R\$ ',
                      hint: '0,00 = grátis',
                      controller: _fee,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: priceInputFormatters,
                    ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text('Cliente pode retirar', style: AppText.labelLg),
                    value: _pickup,
                    onChanged: (v) => setState(() => _pickup = v),
                  ),
                  AppTextField(
                    label: 'Pedido mínimo (opcional)',
                    prefixText: 'R\$ ',
                    controller: _minOrder,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: priceInputFormatters,
                  ),
                  if (_store != null)
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('Loja aberta agora', style: AppText.labelLg),
                      value: _open,
                      onChanged: (v) => setState(() => _open = v),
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
          label: _store == null ? 'Criar minha loja' : 'Salvar alterações',
          icon: _store == null ? Icons.rocket_launch_outlined : Icons.save,
          loading: state.isSaving,
          onPressed: _save,
        ),
      ],
    );
  }

  Future<void> _save() async {
    final form = StoreForm(
      name: _name.text,
      segment: _segment.text,
      description: _description.text,
      whatsapp: _whatsapp.text,
      street: _street.text,
      number: _number.text,
      neighborhood: _neighborhood.text,
      categoryIds: _categories.toList(),
      offersDelivery: _delivery,
      offersPickup: _pickup,
      deliveryFee: _fee.text,
      minOrder: _minOrder.text,
      isOpen: _open,
    );
    final ok = await ref
        .read(storeFormViewModelProvider.notifier)
        .save(form, existing: _store);
    if (!ok || !mounted) return;
    if (_store == null) {
      showAppSnack(context, 'Loja criada! Agora cadastre seus produtos.');
      context.go(Routes.seller);
    } else {
      showAppSnack(context, 'Dados da loja atualizados.');
      goBack(context);
    }
  }
}

class _Intro extends StatelessWidget {
  const _Intro();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      ),
      child: Row(
        children: [
          const Icon(Icons.storefront, color: Colors.white, size: 36),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Venda no FeiraOn',
                  style: AppText.headlineSm.copyWith(color: Colors.white),
                ),
                Text(
                  'Cadastre sua loja em 1 minuto. Você recebe os pedidos '
                  'pelo app e combina o pagamento direto com o cliente.',
                  style: AppText.bodySm.copyWith(color: Colors.white),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
