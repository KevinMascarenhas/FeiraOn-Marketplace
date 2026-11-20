import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/models/order.dart';
import '../../../utils/formatters.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/empty_state.dart';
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
          _InfoLine(
            icon: pickup ? Icons.storefront_outlined : Icons.two_wheeler,
            text: pickup
                ? 'Cliente vai retirar na loja'
                : 'Entregar em: ${order.address?.summary ?? 'endereço não informado'}'
                      '${order.address?.complement == null ? '' : ' (${order.address!.complement})'}',
          ),
          if (order.address?.reference != null)
            _InfoLine(
              icon: Icons.place_outlined,
              text: 'Referência: ${order.address!.reference}',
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
