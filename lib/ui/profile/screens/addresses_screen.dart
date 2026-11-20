import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../domain/models/address.dart';
import '../../../routing/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/form_widgets.dart';
import '../../core/widgets/ui_kit.dart';
import '../view_models/addresses_view_model.dart';

/// Meus endereços (`/perfil/enderecos`).
class AddressesScreen extends ConsumerWidget {
  const AddressesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final addresses = ref.watch(addressesProvider);
    final list = addresses.value ?? const <Address>[];

    return Scaffold(
      backgroundColor: AppColors.surfacePage,
      appBar: const AppTopBar(title: 'Meus endereços', showBack: true),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(Routes.addressNew),
        backgroundColor: AppColors.primaryContainer,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_location_alt_outlined),
        label: const Text('Novo endereço'),
      ),
      body: addresses.isLoading && list.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : list.isEmpty
          ? const EmptyState(
              icon: Icons.map_outlined,
              title: 'Nenhum endereço salvo',
              message:
                  'Cadastre onde você quer receber seus pedidos em Feira de '
                  'Santana.',
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
              itemCount: list.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, i) => _AddressCard(address: list[i]),
            ),
    );
  }
}

class _AddressCard extends ConsumerWidget {
  const _AddressCard({required this.address});

  final Address address;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AppCard(
      onTap: () => context.push(Routes.addressEdit, extra: address),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: const BoxDecoration(
              color: AppColors.surfaceContainer,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.home_outlined, color: AppColors.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(address.label, style: AppText.labelLg),
                    if (address.isDefault) ...[
                      const SizedBox(width: 8),
                      const Pill(label: 'Padrão'),
                    ],
                  ],
                ),
                Text(address.summary, style: AppText.bodySm),
                if ((address.complement ?? '').isNotEmpty)
                  Text(
                    address.complement!,
                    style: AppText.bodySm.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Excluir',
            icon: const Icon(Icons.delete_outline),
            color: AppColors.error,
            onPressed: () => _delete(context, ref),
          ),
        ],
      ),
    );
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Excluir endereço?'),
        content: Text(address.summary),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final error = await ref
        .read(addressFormViewModelProvider.notifier)
        .delete(address.id);
    if (context.mounted) showAppSnack(context, error ?? 'Endereço excluído.');
  }
}

/// Novo endereço (`/perfil/enderecos/novo`) ou edição (`.../editar`,
/// com o endereço em `extra`).
class AddressFormScreen extends ConsumerStatefulWidget {
  const AddressFormScreen({this.address, super.key});

  final Address? address;

  @override
  ConsumerState<AddressFormScreen> createState() => _AddressFormScreenState();
}

class _AddressFormScreenState extends ConsumerState<AddressFormScreen> {
  late final _label = TextEditingController(
    text: widget.address?.label ?? 'Casa',
  );
  late final _street = TextEditingController(text: widget.address?.street);
  late final _number = TextEditingController(text: widget.address?.number);
  late final _neighborhood = TextEditingController(
    text: widget.address?.neighborhood,
  );
  late final _complement = TextEditingController(
    text: widget.address?.complement,
  );
  late final _reference = TextEditingController(
    text: widget.address?.reference,
  );
  late final _zip = TextEditingController(text: widget.address?.zipCode);
  late bool _isDefault = widget.address?.isDefault ?? false;

  @override
  void dispose() {
    for (final c in [
      _label,
      _street,
      _number,
      _neighborhood,
      _complement,
      _reference,
      _zip,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(addressFormViewModelProvider);
    final editing = widget.address != null;

    return Scaffold(
      backgroundColor: AppColors.surfacePage,
      appBar: AppTopBar(
        title: editing ? 'Editar endereço' : 'Novo endereço',
        showBack: true,
      ),
      bottomNavigationBar: BottomActionBar(
        label: 'Salvar endereço',
        icon: Icons.save_outlined,
        loading: state.isSaving,
        onPressed: _save,
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          FormSection(
            title: 'Endereço em Feira de Santana - BA',
            icon: Icons.location_on_outlined,
            children: [
              AppTextField(
                label: 'Nome do endereço (Casa, Trabalho...)',
                controller: _label,
              ),
              AppTextField(
                label: 'Rua / Avenida',
                controller: _street,
                textCapitalization: TextCapitalization.words,
              ),
              Row(
                children: [
                  Expanded(
                    child: AppTextField(label: 'Número', controller: _number),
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
              AppTextField(
                label: 'Complemento (opcional)',
                controller: _complement,
              ),
              AppTextField(
                label: 'Ponto de referência (opcional)',
                controller: _reference,
              ),
              AppTextField(
                label: 'CEP (opcional)',
                controller: _zip,
                keyboardType: TextInputType.number,
                inputFormatters: digitsInputFormatters,
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('Usar como padrão', style: AppText.labelLg),
                value: _isDefault,
                onChanged: (v) => setState(() => _isDefault = v),
              ),
            ],
          ),
          if (state.errorMessage != null) ...[
            const SizedBox(height: 12),
            FormErrorBanner(message: state.errorMessage!),
          ],
        ],
      ),
    );
  }

  Future<void> _save() async {
    String? optional(TextEditingController c) =>
        c.text.trim().isEmpty ? null : c.text.trim();
    final address = Address(
      id: widget.address?.id ?? '',
      label: _label.text.trim().isEmpty ? 'Casa' : _label.text.trim(),
      street: _street.text.trim(),
      number: _number.text.trim(),
      neighborhood: _neighborhood.text.trim(),
      complement: optional(_complement),
      reference: optional(_reference),
      zipCode: optional(_zip),
      isDefault: _isDefault,
    );
    final ok = await ref
        .read(addressFormViewModelProvider.notifier)
        .save(address);
    if (ok && mounted) {
      showAppSnack(context, 'Endereço salvo.');
      goBack(context);
    }
  }
}
