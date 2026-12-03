import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../data/providers.dart';
import '../../../domain/models/store.dart';
import '../../../domain/models/store_legal.dart';
import '../../../routing/routes.dart';
import '../../../utils/document_input_formatter.dart';
import '../../../utils/documents.dart';
import '../../../utils/formatters.dart';
import '../../auth/widgets/verify_email_panel.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';
import '../../core/view_models/user_location_view_model.dart';
import '../../core/widgets/district_picker.dart';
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
  final _document = TextEditingController();
  late String? _hubId = _store?.hubId;
  late double? _latitude = _store?.latitude;
  late double? _longitude = _store?.longitude;
  bool _locating = false;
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
  bool _legalFilled = false;

  Future<void> _pickDistrict() async {
    final current = _neighborhood.text.trim();
    final picked = await showDistrictPicker(
      context,
      multiple: false,
      selected: {if (current.isNotEmpty) current},
    );
    if (picked == null || picked.isEmpty || !mounted) return;
    setState(() => _neighborhood.text = picked.first);
  }

  @override
  void dispose() {
    for (final c in [
      _name,
      _document,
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
    final catalog = ref.watch(catalogRepositoryProvider);
    final categories = catalog.categories();
    final hubs = catalog.hubs();
    // Loja já cadastrada: preenche o documento salvo (uma vez).
    if (_store != null && !_legalFilled) {
      final legal = ref.watch(sellerStoreLegalProvider);
      if (legal.hasValue) {
        _legalFilled = true;
        final value = legal.value;
        if (value != null) _document.text = value.formatted;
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
                title: 'O que você vende?',
                icon: Icons.category_outlined,
                children: [
                  Text(
                    'Escolha uma ou mais opções. A primeira é o ramo '
                    'principal da loja.',
                    style: AppText.bodySm.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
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
                title: 'Documento da loja',
                icon: Icons.badge_outlined,
                children: [
                  Text(
                    'Obrigatório. Fica guardado em área privada (só você e a '
                    'equipe FeiraOn veem) e serve para conferir a loja e '
                    'dar o selo de verificada.',
                    style: AppText.bodySm.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  _DocumentField(
                    controller: _document,
                    onChanged: () => setState(() {}),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              FormSection(
                title: 'Polo comercial',
                icon: Icons.location_city_outlined,
                children: [
                  DropdownButtonFormField<String?>(
                    initialValue: hubs.any((h) => h.id == _hubId)
                        ? _hubId
                        : null,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'A loja fica em algum polo?',
                    ),
                    items: [
                      const DropdownMenuItem<String?>(
                        child: Text('Nenhum (loja de rua ou feira)'),
                      ),
                      for (final hub in hubs)
                        DropdownMenuItem<String?>(
                          value: hub.id,
                          child: Text(hub.name),
                        ),
                    ],
                    onChanged: (value) => setState(() => _hubId = value),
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
                        // Escolha da lista oficial de bairros de Feira, para a
                        // loja aparecer no filtro "Bairro" da busca.
                        child: AppTextField(
                          label: 'Bairro',
                          controller: _neighborhood,
                          readOnly: true,
                          onTap: _pickDistrict,
                          suffixIcon: const Icon(Icons.keyboard_arrow_down),
                        ),
                      ),
                    ],
                  ),
                  _LocationRow(
                    hasLocation: _latitude != null && _longitude != null,
                    loading: _locating,
                    onUseCurrent: _useCurrentLocation,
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

  /// Marca a posição da loja com o GPS do aparelho (o lojista precisa
  /// estar na loja).
  Future<void> _useCurrentLocation() async {
    setState(() => _locating = true);
    final viewModel = ref.read(userLocationViewModelProvider.notifier);
    final position = await viewModel.request();
    if (!mounted) return;
    setState(() {
      _locating = false;
      if (position != null) {
        _latitude = position.latitude;
        _longitude = position.longitude;
      }
    });
    showAppSnack(
      context,
      position != null
          ? 'Localização da loja marcada.'
          : ref.read(userLocationViewModelProvider).error ??
                'Não foi possível obter a localização.',
    );
  }

  /// "Moda • Calçados" a partir das categorias escolhidas (até 3).
  String _segmentFrom(List<String> ids) {
    final catalog = ref.read(catalogRepositoryProvider);
    return ids
        .map((id) => catalog.categoryById(id)?.name)
        .whereType<String>()
        .take(3)
        .join(' • ');
  }

  Future<void> _save() async {
    final categoryIds = _categories.toList();
    final form = StoreForm(
      name: _name.text,
      segment: _segmentFrom(categoryIds),
      description: _description.text,
      whatsapp: _whatsapp.text,
      street: _street.text,
      number: _number.text,
      neighborhood: _neighborhood.text,
      categoryIds: categoryIds,
      offersDelivery: _delivery,
      offersPickup: _pickup,
      deliveryFee: _fee.text,
      minOrder: _minOrder.text,
      isOpen: _open,
      document: _document.text,
      hubId: _hubId,
      latitude: _latitude,
      longitude: _longitude,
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

/// Campo único de CPF ou CNPJ: descobre o tipo pelo que é digitado, coloca
/// a máscara e avisa na hora se o documento completo é inválido.
class _DocumentField extends StatelessWidget {
  const _DocumentField({required this.controller, required this.onChanged});

  final TextEditingController controller;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final text = controller.text;
    final kind = StoreDocumentType.detect(text);
    final complete = isDocumentComplete(text);
    final valid = complete && isValidDocument(text);
    return AppTextField(
      label: 'CPF ou CNPJ',
      hint: '000.000.000-00 ou 00.000.000/0000-00',
      controller: controller,
      // Teclado de texto: o CNPJ novo pode ter letras.
      keyboardType: TextInputType.visiblePassword,
      textCapitalization: TextCapitalization.characters,
      inputFormatters: const [DocumentInputFormatter()],
      onChanged: (_) => onChanged(),
      helperText: text.isEmpty
          ? 'CPF para quem vende sem empresa aberta; CNPJ para empresa '
                'ou MEI (aceita o CNPJ novo, com letras).'
          : complete
          ? (valid ? '${kind.label} válido' : null)
          : '${normalizeDocument(text).length} caracteres. O CPF tem 11 '
                'números e o CNPJ, 14 caracteres.',
      errorText: complete && !valid
          ? '${kind.label} inválido. Confira os números.'
          : null,
      suffixIcon: valid
          ? const Icon(Icons.check_circle, color: AppColors.primary)
          : null,
    );
  }
}

/// Localização da loja para "Lojas próximas".
class _LocationRow extends StatelessWidget {
  const _LocationRow({
    required this.hasLocation,
    required this.loading,
    required this.onUseCurrent,
  });

  final bool hasLocation;
  final bool loading;
  final VoidCallback onUseCurrent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: hasLocation
            ? AppColors.secondaryContainer.withValues(alpha: 0.4)
            : AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                hasLocation ? Icons.check_circle : Icons.location_off_outlined,
                size: 18,
                color: hasLocation
                    ? AppColors.primary
                    : AppColors.textSecondary,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  hasLocation
                      ? 'Localização da loja marcada'
                      : 'Sem localização: a loja não aparece em "Lojas '
                            'próximas"',
                  style: AppText.labelMd,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Toque no botão estando na loja para marcar o ponto pelo GPS.',
            style: AppText.bodySm.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 8),
          PillButton(
            label: loading
                ? 'Buscando localização...'
                : hasLocation
                ? 'Atualizar com minha localização atual'
                : 'Usar minha localização atual',
            icon: Icons.my_location,
            height: 40,
            background: AppColors.surfaceCard,
            foreground: AppColors.primary,
            shadow: const [],
            onPressed: loading ? null : onUseCurrent,
          ),
        ],
      ),
    );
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
