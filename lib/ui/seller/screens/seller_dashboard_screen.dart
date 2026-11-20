import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../domain/models/store.dart';
import '../../../routing/routes.dart';
import '../../../utils/formatters.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/ui_kit.dart';
import '../view_models/seller_view_models.dart';
import '../widgets/seller_gate.dart';

/// Painel do Vendedor (`/vendedor`).
class SellerDashboardScreen extends StatelessWidget {
  const SellerDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surfacePage,
      appBar: const AppTopBar(title: 'Painel do Vendedor', showBack: true),
      body: SellerGate(builder: (context, store) => _Dashboard(store: store)),
    );
  }
}

class _Dashboard extends ConsumerWidget {
  const _Dashboard({required this.store});

  final Store store;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(sellerDashboardProvider);

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        _StoreHeader(store: store),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            Expanded(
              child: _StatCard(
                label: 'Vendas hoje',
                value: formatPrice(data.todayRevenueCents),
                caption:
                    '${data.todayOrders} '
                    '${data.todayOrders == 1 ? 'pedido' : 'pedidos'}',
                icon: Icons.trending_up,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _StatCard(
                label: 'Novos pedidos',
                value: '${data.pendingOrders}',
                caption: '${data.inProgressOrders} em andamento',
                icon: Icons.notifications_active_outlined,
                highlight: data.pendingOrders > 0,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _StatCard(
                label: 'Produtos ativos',
                value: '${data.activeProducts}',
                caption: data.outOfStockProducts == 0
                    ? 'Estoque em dia'
                    : '${data.outOfStockProducts} sem estoque',
                icon: Icons.inventory_2_outlined,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _StatCard(
                label: 'Ofertas no ar',
                value: '${data.activeOffers}',
                caption: 'Aparecem na Home',
                icon: Icons.local_offer_outlined,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        Text('GERENCIAR', style: AppText.labelMd.copyWith(letterSpacing: 1)),
        const SizedBox(height: AppSpacing.sm),
        _MenuTile(
          icon: Icons.receipt_long_outlined,
          title: 'Pedidos recebidos',
          subtitle: data.pendingOrders == 0
              ? 'Aceite e atualize o status dos pedidos'
              : '${data.pendingOrders} aguardando sua confirmação',
          badge: data.pendingOrders,
          onTap: () => context.push(Routes.sellerOrders),
        ),
        _MenuTile(
          icon: Icons.inventory_2_outlined,
          title: 'Meus produtos',
          subtitle: 'Cadastre, edite preços e estoque',
          onTap: () => context.push(Routes.sellerProducts),
        ),
        _MenuTile(
          icon: Icons.add_box_outlined,
          title: 'Adicionar produto',
          subtitle: 'Fotos, preço, categoria e estoque',
          onTap: () => context.push(Routes.sellerProductNew),
        ),
        _MenuTile(
          icon: Icons.local_offer_outlined,
          title: 'Ofertas',
          subtitle: 'Promoções com prazo de validade',
          onTap: () => context.push(Routes.sellerOffers),
        ),
        _MenuTile(
          icon: Icons.storefront_outlined,
          title: 'Dados da loja',
          subtitle: 'Endereço, entrega, taxa e horário',
          onTap: () => context.push(Routes.sellerStore),
        ),
        _MenuTile(
          icon: Icons.visibility_outlined,
          title: 'Ver minha loja no app',
          subtitle: 'Como os clientes veem sua vitrine',
          onTap: () => context.push(Routes.store(store.id)),
        ),
      ],
    );
  }
}

class _StoreHeader extends ConsumerWidget {
  const _StoreHeader({required this.store});

  final Store store;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        boxShadow: AppShadows.md,
      ),
      child: Row(
        children: [
          const CircleAvatar(
            radius: 24,
            backgroundColor: AppColors.primaryContainer,
            child: Icon(Icons.storefront, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  store.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.headlineSm.copyWith(color: Colors.white),
                ),
                Text(
                  store.isOpen ? 'Aberta para pedidos' : 'Fechada no momento',
                  style: AppText.bodySm.copyWith(
                    color: store.isOpen
                        ? AppColors.primaryFixed
                        : AppColors.tertiaryFixed,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: store.isOpen,
            onChanged: (open) async {
              final error = await ref
                  .read(storeFormViewModelProvider.notifier)
                  .setOpen(store.id, open);
              if (context.mounted) {
                showAppSnack(
                  context,
                  error ?? (open ? 'Loja aberta.' : 'Loja fechada.'),
                );
              }
            },
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.caption,
    required this.icon,
    this.highlight = false,
  });

  final String label;
  final String value;
  final String caption;
  final IconData icon;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      color: highlight ? AppColors.tertiaryFixed : AppColors.surfaceCard,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: AppColors.primary),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  style: AppText.labelMd.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value, style: AppText.headlineLg),
          ),
          Text(
            caption,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.bodySm.copyWith(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.badge = 0,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final int badge;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: AppCard(
        onTap: onTap,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.surfaceContainer,
                borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
              ),
              child: Icon(icon, color: AppColors.primary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppText.labelLg),
                  Text(
                    subtitle,
                    style: AppText.bodySm.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            if (badge > 0)
              Badge(
                label: Text('$badge'),
                backgroundColor: AppColors.statusAlert,
              ),
            const Icon(Icons.chevron_right, color: AppColors.outline),
          ],
        ),
      ),
    );
  }
}
