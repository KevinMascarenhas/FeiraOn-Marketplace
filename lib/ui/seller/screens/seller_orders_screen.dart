import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/models/address.dart';
import '../../../domain/models/order.dart';
import '../../../utils/formatters.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/external_links.dart';
import '../../core/widgets/ui_kit.dart';
import '../../orders/view_models/orders_view_model.dart';
import '../view_models/seller_view_models.dart';
import '../widgets/seller_gate.dart';

/// Pedidos recebidos pela loja (`/vendedor/pedidos`), em tempo real.
class SellerOrdersScreen extends ConsumerWidget {
  const SellerOrdersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tab = ref.watch(sellerOrdersViewModelProvider);
    return Scaffold(
      backgroundColor: AppColors.surfacePage,
      appBar: const AppTopBar(title: 'Pedidos recebidos', showBack: true),
      body: SellerGate(
        builder: (context, store) {
          final all = ref.watch(sellerOrdersProvider);
          final orders = ref.watch(visibleSellerOrdersProvider);
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: SegmentedButton<SellerOrdersTab>(
                  segments: [
                    for (final t in SellerOrdersTab.values)
                      ButtonSegment(value: t, label: Text(t.label)),
                  ],
                  selected: {tab},
                  onSelectionChanged: (s) => ref
                      .read(sellerOrdersViewModelProvider.notifier)
                      .selectTab(s.first),
                ),
              ),
              Expanded(
                child: all.isLoading && orders.isEmpty
                    ? const Center(child: CircularProgressIndicator())
                    : orders.isEmpty
                    ? EmptyState(
                        icon: Icons.receipt_long_outlined,
                        title: tab == SellerOrdersTab.open
                            ? 'Nenhum pedido em aberto'
                            : 'Nenhum pedido finalizado',
                        message: tab == SellerOrdersTab.open
                            ? 'Os pedidos novos aparecem aqui na hora.'
                            : null,
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        itemCount: orders.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (context, i) =>
                            _SellerOrderCard(order: orders[i]),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SellerOrderCard extends ConsumerWidget {
  const _SellerOrderCard({required this.order});

  final Order order;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final next = nextStatuses(order);
    final pickup = order.deliveryType == DeliveryType.pickup;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(order.customerName, style: AppText.headlineSm),
                    Text(
                      '${orderNumber(order.id)} • '
                      '${relativeDateLabel(order.createdAt)}',
                      style: AppText.bodySm.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              _StatusPill(status: order.status),
            ],
          ),
          const Divider(height: 20),
          for (final item in order.items)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                children: [
                  Text('${item.quantity}x', style: AppText.labelLg),
                  const SizedBox(width: 8),
                  Expanded(child: Text(item.name, style: AppText.bodyMd)),
                  Text(formatPrice(item.subtotalCents), style: AppText.bodyMd),
                ],
              ),
            ),
          if (order.deliveryFeeCents > 0)
            Row(
              children: [
                Text(
                  'Taxa de entrega',
                  style: AppText.bodySm.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                const Spacer(),
                Text(
                  formatPrice(order.deliveryFeeCents),
                  style: AppText.bodySm,
                ),
              ],
            ),
          const SizedBox(height: 4),
          Row(
            children: [
              Text('Total', style: AppText.labelLg),
              const Spacer(),
              Text(
                formatPrice(order.totalCents),
                style: AppText.headlineSm.copyWith(color: AppColors.primary),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (pickup)
            const _InfoLine(
              icon: Icons.storefront_outlined,
              text: 'Cliente vai retirar na loja',
            )
          else
            _DeliveryAddressCard(
              address: order.address,
              customerName: order.customerName,
            ),
          _InfoLine(
            icon: Icons.payments_outlined,
            text:
                'Pagamento: ${order.paymentMethod.label} '
                '(${pickup ? 'na retirada' : 'na entrega'})',
          ),
          if (order.customerPhone != null)
            _InfoLine(
              icon: Icons.phone_outlined,
              text: 'Contato: ${order.customerPhone}',
            ),
          if (order.notes != null)
            _InfoLine(icon: Icons.edit_note, text: 'Obs.: ${order.notes}'),
          if (order.status == OrderStatus.outForDelivery ||
              order.status == OrderStatus.readyForPickup)
            const _InfoLine(
              icon: Icons.hourglass_top,
              text: 'Aguardando o cliente confirmar o recebimento no app.',
            ),
          if (next.isNotEmpty) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                for (final (i, status) in next.indexed) ...[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(
                    child: PillButton(
                      label: actionLabelFor(status),
                      background: status == OrderStatus.canceled
                          ? AppColors.errorContainer
                          : AppColors.primaryContainer,
                      foreground: status == OrderStatus.canceled
                          ? AppColors.error
                          : Colors.white,
                      shadow: const [],
                      onPressed: () => _advance(context, ref, status),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _advance(
    BuildContext context,
    WidgetRef ref,
    OrderStatus status,
  ) async {
    if (status == OrderStatus.canceled) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Cancelar este pedido?'),
          content: Text(
            'O cliente ${order.customerName} verá o pedido como cancelado.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Voltar'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              style: TextButton.styleFrom(foregroundColor: AppColors.error),
              child: const Text('Cancelar pedido'),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
    }
    final error = await ref
        .read(sellerOrdersViewModelProvider.notifier)
        .advance(order, status);
    if (context.mounted) {
      showAppSnack(context, error ?? 'Pedido: ${status.label}.');
    }
  }
}

/// Endereço de entrega em destaque, com atalhos para o mapa e para copiar.
class _DeliveryAddressCard extends StatelessWidget {
  const _DeliveryAddressCard({
    required this.address,
    required this.customerName,
  });

  final Address? address;
  final String customerName;

  @override
  Widget build(BuildContext context) {
    final address = this.address;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: address == null
          ? Text(
              'Endereço de entrega não informado. Fale com o cliente.',
              style: AppText.bodySm.copyWith(color: AppColors.error),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.two_wheeler,
                      size: 16,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'ENTREGAR PARA $customerName'.toUpperCase(),
                      style: AppText.labelSm.copyWith(
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                SelectableText(
                  '${address.street}, ${address.number}',
                  style: AppText.labelLg,
                ),
                if (address.complement != null &&
                    address.complement!.trim().isNotEmpty)
                  SelectableText(
                    address.complement!,
                    style: AppText.bodyMd,
                  ),
                SelectableText(
                  '${address.neighborhood} • ${address.city} - '
                  '${address.state}',
                  style: AppText.bodyMd,
                ),
                if (address.zipCode != null &&
                    address.zipCode!.trim().isNotEmpty)
                  SelectableText(
                    'CEP ${address.zipCode}',
                    style: AppText.bodySm.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                if (address.reference != null &&
                    address.reference!.trim().isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Referência: ${address.reference}',
                    style: AppText.bodySm.copyWith(
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: PillButton(
                        label: 'Abrir no mapa',
                        icon: Icons.map_outlined,
                        height: 36,
                        shadow: const [],
                        onPressed: () => openMap(context, address.fullText),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: PillButton(
                        label: 'Copiar',
                        icon: Icons.copy,
                        height: 36,
                        background: AppColors.surfaceCard,
                        foreground: AppColors.primary,
                        shadow: const [],
                        onPressed: () async {
                          await Clipboard.setData(
                            ClipboardData(text: address.fullText),
                          );
                          if (context.mounted) {
                            showAppSnack(context, 'Endereço copiado');
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: AppColors.textSecondary),
          const SizedBox(width: 6),
          Expanded(child: Text(text, style: AppText.bodySm)),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.status});

  final OrderStatus status;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (status) {
      OrderStatus.pending => (
        AppColors.tertiaryFixed,
        AppColors.onTertiaryFixed,
      ),
      OrderStatus.canceled => (AppColors.errorContainer, AppColors.error),
      OrderStatus.delivered => (
        AppColors.surfaceContainer,
        AppColors.textSecondary,
      ),
      _ => (AppColors.secondaryContainer, AppColors.onSecondaryContainer),
    };
    return Pill(label: status.label, background: bg, foreground: fg);
  }
}
