import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../domain/models/address.dart';
import '../../../domain/models/order.dart';
import '../../../routing/routes.dart';
import '../../../utils/formatters.dart';
import '../../../data/providers.dart';
import '../../auth/widgets/verify_email_panel.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/form_widgets.dart';
import '../../core/widgets/ui_kit.dart';
import '../../profile/view_models/addresses_view_model.dart';
import '../view_models/checkout_view_model.dart';

/// Finalizar compra (`/checkout`, exige login).
///
/// O carrinho é dividido por loja: cada loja recebe o seu pedido. O
/// pagamento é combinado na entrega/retirada (ADR-06).
class CheckoutScreen extends ConsumerWidget {
  const CheckoutScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(checkoutViewModelProvider);
    final groups = ref.watch(checkoutGroupsProvider);
    final viewModel = ref.read(checkoutViewModelProvider.notifier);

    if (groups.isEmpty) {
      return Scaffold(
        appBar: const AppTopBar(title: 'Finalizar pedido', showBack: true),
        body: EmptyState(
          icon: Icons.shopping_cart_outlined,
          title: 'Seu carrinho está vazio',
          message: 'Adicione produtos das lojas de Feira para continuar.',
          actionLabel: 'Ver ofertas',
          onAction: () => context.go(Routes.home),
        ),
      );
    }

    final verified = ref.watch(emailVerifiedProvider);
    final total = groups.fold(0, (sum, g) => sum + g.totalCents);
    final fees = groups.fold(0, (sum, g) => sum + g.deliveryFeeCents);
    final subtotal = total - fees;

    return Scaffold(
      backgroundColor: AppColors.surfacePage,
      appBar: const AppTopBar(title: 'Finalizar pedido', showBack: true),
      bottomNavigationBar: !verified
          ? null
          : BottomActionBar(
        label: groups.length > 1
            ? 'Enviar ${groups.length} pedidos'
            : 'Confirmar pedido',
        icon: Icons.check_circle_outline,
        loading: state.isSubmitting,
        caption: Row(
          children: [
            Text('Total', style: AppText.bodyMd),
            const Spacer(),
            Text(
              formatPrice(total),
              style: AppText.headlineSm.copyWith(color: AppColors.primary),
            ),
          ],
        ),
        onPressed: () => _submit(context, ref),
      ),
      body: VerifiedEmailGate(
        reason: 'Para finalizar o pedido, confirme seu e-mail.',
        child: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          if (groups.length > 1) ...[
            _InfoBanner(
              text:
                  'Seu carrinho tem produtos de ${groups.length} lojas. Cada '
                  'loja recebe o seu pedido e cuida da própria entrega.',
            ),
            const SizedBox(height: 12),
          ],
          FormSection(
            title: 'Como você quer receber?',
            icon: Icons.local_shipping_outlined,
            children: [
              SegmentedButton<DeliveryType>(
                segments: const [
                  ButtonSegment(
                    value: DeliveryType.delivery,
                    label: Text('Entrega'),
                    icon: Icon(Icons.two_wheeler),
                  ),
                  ButtonSegment(
                    value: DeliveryType.pickup,
                    label: Text('Retirar na loja'),
                    icon: Icon(Icons.storefront_outlined),
                  ),
                ],
                selected: {state.deliveryType},
                onSelectionChanged: (s) => viewModel.setDeliveryType(s.first),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (state.deliveryType == DeliveryType.delivery) ...[
            _AddressSection(selectedId: state.addressId),
            const SizedBox(height: 12),
          ],
          FormSection(
            title:
                'Pagamento na ${state.deliveryType == DeliveryType.pickup ? 'retirada' : 'entrega'}',
            icon: Icons.payments_outlined,
            children: [
              for (final method in PaymentMethod.values)
                _ChoiceTile(
                  selected: state.paymentMethod == method,
                  title: method.label,
                  icon: switch (method) {
                    PaymentMethod.pix => Icons.pix,
                    PaymentMethod.cash => Icons.payments_outlined,
                    PaymentMethod.card => Icons.credit_card,
                  },
                  onTap: () => viewModel.setPaymentMethod(method),
                ),
              const SizedBox(height: 4),
              Text(
                'Você paga direto ao lojista. Nada é cobrado pelo app.',
                style: AppText.bodySm.copyWith(color: AppColors.textSecondary),
              ),
            ],
          ),
          const SizedBox(height: 12),
          FormSection(
            title: 'Resumo',
            icon: Icons.receipt_long_outlined,
            children: [
              for (final group in groups) ...[
                _GroupSummary(group: group),
                const Divider(height: 24),
              ],
              _TotalRow(label: 'Produtos', value: formatPrice(subtotal)),
              _TotalRow(
                label: 'Entrega',
                value: fees == 0 ? 'Grátis' : formatPrice(fees),
              ),
              _TotalRow(label: 'Total', value: formatPrice(total), bold: true),
            ],
          ),
          const SizedBox(height: 12),
          FormSection(
            title: 'Observações (opcional)',
            icon: Icons.edit_note,
            children: [
              AppTextField(
                label: 'Ex.: troco para R\$ 50, ponto de referência...',
                maxLines: 3,
                onChanged: viewModel.setNotes,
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
    );
  }

  Future<void> _submit(BuildContext context, WidgetRef ref) async {
    final count = await ref.read(checkoutViewModelProvider.notifier).submit();
    if (count == 0 || !context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(
          Icons.check_circle,
          color: AppColors.primaryContainer,
          size: 48,
        ),
        title: Text(count > 1 ? 'Pedidos enviados!' : 'Pedido enviado!'),
        content: Text(
          count > 1
              ? 'As $count lojas já receberam seus pedidos. Acompanhe o '
                    'status em "Pedidos".'
              : 'A loja já recebeu seu pedido. Acompanhe o status em '
                    '"Pedidos".',
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Ver meus pedidos'),
          ),
        ],
      ),
    );
    if (context.mounted) context.go(Routes.orders);
  }
}

class _AddressSection extends ConsumerWidget {
  const _AddressSection({required this.selectedId});

  final String? selectedId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final addresses = ref.watch(addressesProvider);
    final list = addresses.value ?? const <Address>[];
    final selected = selectedAddress(list, selectedId);

    return FormSection(
      title: 'Endereço de entrega',
      icon: Icons.location_on_outlined,
      trailing: TextButton.icon(
        onPressed: () => context.push(Routes.addressNew),
        icon: const Icon(Icons.add, size: 18),
        label: const Text('Novo'),
      ),
      children: [
        if (addresses.isLoading && list.isEmpty)
          const Center(child: CircularProgressIndicator())
        else if (list.isEmpty)
          Text(
            'Nenhum endereço salvo. Toque em "Novo" para cadastrar.',
            style: AppText.bodyMd.copyWith(color: AppColors.textSecondary),
          )
        else
          for (final address in list)
            _ChoiceTile(
              selected: address.id == selected?.id,
              title: address.label,
              subtitle: address.summary,
              icon: Icons.home_outlined,
              onTap: () => ref
                  .read(checkoutViewModelProvider.notifier)
                  .selectAddress(address.id),
            ),
      ],
    );
  }
}

/// Opção de escolha única (substitui o Radio, que mudou de API no Flutter).
class _ChoiceTile extends StatelessWidget {
  const _ChoiceTile({
    required this.selected,
    required this.title,
    required this.icon,
    required this.onTap,
    this.subtitle,
  });

  final bool selected;
  final String title;
  final String? subtitle;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: selected ? AppColors.secondaryContainer : AppColors.surfacePage,
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                Icon(icon, size: 20, color: AppColors.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: AppText.labelLg),
                      if (subtitle != null)
                        Text(
                          subtitle!,
                          style: AppText.bodySm.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                    ],
                  ),
                ),
                Icon(
                  selected
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                  color: selected
                      ? AppColors.primaryContainer
                      : AppColors.outline,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GroupSummary extends StatelessWidget {
  const _GroupSummary({required this.group});

  final CheckoutGroup group;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(
              Icons.storefront_outlined,
              size: 16,
              color: AppColors.primary,
            ),
            const SizedBox(width: 6),
            Expanded(child: Text(group.storeName, style: AppText.labelLg)),
            Text(formatPrice(group.totalCents), style: AppText.labelMd),
          ],
        ),
        const SizedBox(height: 6),
        for (final item in group.items)
          Padding(
            padding: const EdgeInsets.only(bottom: 2),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${item.quantity}x ${item.product.name}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.bodySm,
                  ),
                ),
                Text(
                  formatPrice(item.subtotalCents),
                  style: AppText.bodySm.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        if (group.deliveryFeeCents > 0)
          Text(
            'Taxa de entrega: ${formatPrice(group.deliveryFeeCents)}',
            style: AppText.bodySm.copyWith(color: AppColors.textSecondary),
          ),
        if (group.problem != null) ...[
          const SizedBox(height: 6),
          Text(
            group.problem!,
            style: AppText.bodySm.copyWith(color: AppColors.error),
          ),
        ],
      ],
    );
  }
}

class _TotalRow extends StatelessWidget {
  const _TotalRow({
    required this.label,
    required this.value,
    this.bold = false,
  });

  final String label;
  final String value;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final style = bold ? AppText.labelLg : AppText.bodyMd;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Text(label, style: style),
          const Spacer(),
          Text(value, style: style),
        ],
      ),
    );
  }
}

class _InfoBanner extends StatelessWidget {
  const _InfoBanner({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.tertiaryFixed,
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline, color: AppColors.onTertiaryFixed),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              text,
              style: AppText.bodySm.copyWith(color: AppColors.onTertiaryFixed),
            ),
          ),
        ],
      ),
    );
  }
}
