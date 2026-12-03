import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../data/providers.dart';
import '../../../domain/models/listings.dart';
import '../../../domain/models/order.dart';
import '../../../routing/routes.dart';
import '../../../utils/formatters.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/app_icons.dart';
import '../../core/widgets/external_links.dart';
import '../../core/widgets/feiraon_logo.dart';
import '../../core/widgets/net_image.dart';
import '../../core/widgets/ui_kit.dart';
import '../view_models/orders_view_model.dart';

/// Protótipo: "Meus Pedidos — FeiraOn".
class OrdersScreen extends ConsumerWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tab = ref.watch(ordersViewModelProvider);
    final counts = ref.watch(ordersCountProvider);
    final orders = ref.watch(visibleOrdersProvider);
    final isGuest = ref.watch(authStateProvider.select((s) => s.value == null));
    final loading = ref.watch(customerOrdersProvider).isLoading;

    return Scaffold(
      appBar: const AppTopBar(title: 'Pedidos', showBack: true),
      body: ListView(
        padding: const EdgeInsets.only(bottom: AppSpacing.lg),
        children: [
          const _Header(),
          Container(
            decoration: const BoxDecoration(
              color: AppColors.surface,
              boxShadow: AppShadows.sm,
            ),
            child: HorizontalList(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.margin,
                vertical: 12,
              ),
              children: [
                for (final item in OrdersTab.values)
                  FilterChipButton(
                    label: item.label,
                    count: counts[item] ?? 0,
                    selected: item == tab,
                    unselectedColor: AppColors.surfaceContainer,
                    onTap: () => ref
                        .read(ordersViewModelProvider.notifier)
                        .selectTab(item),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: AppSpacing.horizontal,
            child: Column(
              children: [
                if (isGuest)
                  const _GuestOrders()
                else if (loading && orders.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(AppSpacing.xl),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (orders.isEmpty)
                  const _EmptyOrders()
                else
                  for (var i = 0; i < orders.length; i++) ...[
                    if (i > 0) const SizedBox(height: AppSpacing.md),
                    _OrderCard(order: orders[i]),
                  ],
                const SizedBox(height: AppSpacing.lg),
                const _LocalCommerceCard(),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.verified_user_outlined,
                      size: 16,
                      color: AppColors.textSecondary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Compra 100% protegida pelo FeiraOn',
                      style: AppText.bodySm.copyWith(
                        color: AppColors.textSecondary,
                      ),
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

class _Header extends ConsumerWidget {
  const _Header();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ClipRect(
      child: ColoredBox(
        color: AppColors.primary,
        child: Stack(
          children: [
            Positioned(
              right: -24,
              bottom: -24,
              child: Container(
                width: 128,
                height: 128,
                decoration: BoxDecoration(
                  color: AppColors.primaryContainer.withValues(alpha: 0.2),
                  shape: BoxShape.circle,
                ),
              ),
            ),
            Positioned(
              left: 140,
              top: -40,
              child: Container(
                width: 112,
                height: 112,
                decoration: BoxDecoration(
                  color: AppColors.secondaryContainer.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.margin,
                vertical: 20,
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
                              color: AppColors.secondaryFixed,
                              size: 18,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'FEIRA DE SANTANA — BA',
                              style: AppText.labelSm.copyWith(
                                color: AppColors.secondaryFixed,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Meus Pedidos',
                          style: AppText.headlineLg.copyWith(
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          'Acompanhe suas compras locais em tempo real',
                          style: AppText.bodySm.copyWith(
                            color: AppColors.secondaryFixedDim,
                          ),
                        ),
                      ],
                    ),
                  ),
                  CircleIconButton(
                    icon: Icons.contact_support_outlined,
                    color: Colors.white,
                    background: AppColors.primaryContainer.withValues(
                      alpha: 0.4,
                    ),
                    tooltip: 'Ajuda e suporte',
                    onPressed: () => openSupport(context, ref),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OrderCard extends ConsumerWidget {
  const _OrderCard({required this.order});

  final OrderListing order;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final active = order.inProgress;
    final delivered = order.status == OrderStatus.delivered;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainer,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                  boxShadow: AppShadows.sm,
                ),
                child: Icon(
                  appIcon(order.storeIcon),
                  color: active ? AppColors.primary : AppColors.textSecondary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Toque no nome abre a loja.
                    InkWell(
                      borderRadius: BorderRadius.circular(
                        AppSpacing.radiusSm,
                      ),
                      onTap: () => _openStore(context, ref),
                      child: Text(
                        order.storeName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.headlineSm.copyWith(
                          decoration: TextDecoration.underline,
                          decorationColor: AppColors.outlineVariant,
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        const Icon(
                          Icons.storefront_outlined,
                          size: 14,
                          color: AppColors.textSecondary,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            order.storeLocation,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.bodySm.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    order.number,
                    style: AppText.labelSm.copyWith(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 4),
                  _StatusBadge(status: order.status),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          // Toque no produto abre a página dele.
          Material(
            color: AppColors.surfacePage,
            borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
            child: InkWell(
              borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
              onTap: () => _openProduct(context, ref),
              child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                NetImage(url: order.imageUrl, width: 64, height: 64, radius: 6),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        order.productName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.labelLg,
                      ),
                      Text(
                        order.itemDetail,
                        style: AppText.bodySm.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Text(
                            formatPrice(order.totalCents),
                            style: AppText.labelMd.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const Spacer(),
                          if (order.paymentConfirmed)
                            const Icon(
                              Icons.check_circle_outline,
                              size: 14,
                              color: AppColors.primaryContainer,
                            ),
                          const SizedBox(width: 4),
                          Text(
                            order.paymentLabel,
                            style: order.paymentConfirmed
                                ? AppText.labelSm.copyWith(
                                    color: AppColors.primaryContainer,
                                  )
                                : AppText.bodySm.copyWith(
                                    color: AppColors.textSecondary,
                                  ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right,
                  color: AppColors.textSecondary,
                ),
              ],
            ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Icon(
                active ? Icons.schedule : Icons.event_available_outlined,
                size: 16,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: 4),
              Text(
                order.dateLabel,
                style: AppText.bodySm.copyWith(color: AppColors.textSecondary),
              ),
              const Spacer(),
              Icon(
                active ? Icons.two_wheeler : Icons.verified_outlined,
                size: 16,
                color: AppColors.primary,
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  order.statusNote,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.bodySm.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: active
                ? [
                    Expanded(
                      child: order.status == OrderStatus.pending
                          ? PillButton(
                              label: 'Cancelar',
                              icon: Icons.close,
                              background: AppColors.errorContainer,
                              foreground: AppColors.error,
                              shadow: const [],
                              onPressed: () => _cancel(context, ref),
                            )
                          : order.awaitingConfirmation
                          // Quem marca como entregue é o cliente.
                          ? PillButton(
                              label: order.isPickup
                                  ? 'Já retirei'
                                  : 'Recebi o pedido',
                              icon: Icons.check_circle_outline,
                              onPressed: () => _confirmDelivery(context, ref),
                            )
                          : PillButton(
                              label: 'Acompanhar',
                              icon: Icons.near_me_outlined,
                              onPressed: () => _openTracking(context),
                            ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: PillButton(
                        label: 'Falar com Lojista',
                        icon: Icons.chat_outlined,
                        background: AppColors.surfaceContainer,
                        foreground: AppColors.secondary,
                        shadow: const [],
                        onPressed: () => openWhatsApp(
                          context,
                          ref
                              .read(catalogRepositoryProvider)
                              .storeById(order.storeId)
                              ?.store
                              .whatsapp,
                          message:
                              'Olá! Sobre o meu pedido ${order.number} '
                              'feito pelo FeiraOn.',
                        ),
                      ),
                    ),
                  ]
                : [
                    Expanded(
                      child: PillButton(
                        label: 'Comprar de Novo',
                        icon: Icons.replay,
                        background: AppColors.surfaceContainer,
                        foreground: AppColors.onSurface,
                        shadow: const [],
                        onPressed: () => _buyAgain(context, ref),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: PillButton(
                        label: 'Avaliar Loja',
                        icon: Icons.star_outline_rounded,
                        background: AppColors.surfaceContainerHigh,
                        foreground: AppColors.primary,
                        shadow: const [],
                        onPressed: delivered
                            ? () => _openReview(context, ref)
                            : null,
                      ),
                    ),
                  ],
          ),
        ],
      ),
    );
  }

  Future<void> _cancel(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Cancelar pedido?'),
        content: Text(
          'O pedido ${order.number} da ${order.storeName} será cancelado.',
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
    final error = await ref
        .read(ordersViewModelProvider.notifier)
        .cancel(order);
    if (context.mounted) {
      showAppSnack(context, error ?? 'Pedido cancelado.');
    }
  }

  void _openTracking(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (_) => _TrackingSheet(order: order),
    );
  }

  /// Coloca os produtos do pedido no carrinho e abre o carrinho.
  void _buyAgain(BuildContext context, WidgetRef ref) {
    final added = ref.read(ordersViewModelProvider.notifier).buyAgain(order);
    if (added == 0) {
      showAppSnack(
        context,
        'Os produtos deste pedido não estão mais disponíveis.',
      );
      return;
    }
    if (added < order.items.length) {
      showAppSnack(
        context,
        'Alguns produtos do pedido não estão mais disponíveis.',
      );
    }
    context.push(Routes.cart);
  }

  void _openStore(BuildContext context, WidgetRef ref) {
    if (ref.read(catalogRepositoryProvider).storeById(order.storeId) == null) {
      showAppSnack(context, 'Esta loja não está mais no FeiraOn.');
      return;
    }
    context.push(Routes.store(order.storeId));
  }

  void _openProduct(BuildContext context, WidgetRef ref) {
    final exists =
        ref.read(catalogRepositoryProvider).productById(order.productId) !=
        null;
    if (!exists) {
      showAppSnack(context, 'Este produto não está mais disponível.');
      return;
    }
    context.push(Routes.product(order.productId));
  }

  Future<void> _confirmDelivery(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(order.isPickup ? 'Já retirou o pedido?' : 'Recebeu o pedido?'),
        content: Text(
          'Confirme só se o pedido ${order.number} da ${order.storeName} '
          'já está com você. Depois disso você pode avaliar a compra.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Ainda não'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Sim, recebi'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final error = await ref
        .read(ordersViewModelProvider.notifier)
        .confirmDelivery(order);
    if (context.mounted) {
      showAppSnack(context, error ?? 'Pedido entregue. Que tal avaliar?');
    }
  }

  Future<void> _openReview(BuildContext context, WidgetRef ref) async {
    final result = await showModalBottomSheet<(int, String)>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _ReviewSheet(storeName: order.storeName),
    );
    if (result == null || !context.mounted) return;
    final error = await ref
        .read(ordersViewModelProvider.notifier)
        .review(order, rating: result.$1, comment: result.$2);
    if (context.mounted) {
      showAppSnack(context, error ?? 'Obrigado! Sua avaliação foi enviada.');
    }
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});

  final OrderStatus status;

  @override
  Widget build(BuildContext context) {
    return switch (status) {
      OrderStatus.delivered => const Pill(
        label: 'Entregue',
        icon: Icons.done_all,
        background: AppColors.surfaceContainer,
        foreground: AppColors.textSecondary,
      ),
      OrderStatus.canceled => const Pill(
        label: 'Cancelado',
        icon: Icons.cancel_outlined,
        background: AppColors.errorContainer,
        foreground: AppColors.error,
      ),
      OrderStatus.outForDelivery => const Pill(label: 'A caminho', dot: true),
      _ => Pill(label: status.label, dot: true),
    };
  }
}

class _ReviewSheet extends StatefulWidget {
  const _ReviewSheet({required this.storeName});

  final String storeName;

  @override
  State<_ReviewSheet> createState() => _ReviewSheetState();
}

class _ReviewSheetState extends State<_ReviewSheet> {
  int _stars = 0;
  final _comment = TextEditingController();

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        20 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.star_outline_rounded, color: AppColors.primary),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'Avaliar ${widget.storeName}',
                  style: AppText.headlineSm,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Como foi sua experiência de compra e atendimento?',
            style: AppText.bodySm.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 1; i <= 5; i++)
                IconButton(
                  iconSize: 36,
                  onPressed: () => setState(() => _stars = i),
                  icon: Icon(
                    Icons.star_rounded,
                    color: i <= _stars
                        ? AppColors.tertiaryFixedDim
                        : AppColors.surfaceContainerHighest,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _comment,
            maxLines: 4,
            maxLength: 500,
            decoration: InputDecoration(
              hintText: 'Deixe um comentário sobre o produto e agilidade...',
              hintStyle: AppText.bodySm.copyWith(
                color: AppColors.textSecondary,
              ),
              fillColor: AppColors.surfacePage,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          PillButton(
            label: 'Enviar Avaliação',
            height: 48,
            style: AppText.labelLg,
            onPressed: _stars == 0
                ? null
                : () => Navigator.pop(context, (_stars, _comment.text.trim())),
          ),
        ],
      ),
    );
  }
}

/// Linha do tempo do pedido (status atual destacado).
class _TrackingSheet extends StatelessWidget {
  const _TrackingSheet({required this.order});

  final OrderListing order;

  @override
  Widget build(BuildContext context) {
    final pickup = order.isPickup;
    final steps = [
      OrderStatus.pending,
      OrderStatus.confirmed,
      OrderStatus.preparing,
      pickup ? OrderStatus.readyForPickup : OrderStatus.outForDelivery,
      OrderStatus.delivered,
    ];
    final current = steps.indexOf(order.status);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Pedido ${order.number}', style: AppText.headlineSm),
            Text(
              order.storeName,
              style: AppText.bodyMd.copyWith(color: AppColors.textSecondary),
            ),
            const SizedBox(height: AppSpacing.md),
            for (var i = 0; i < steps.length; i++)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    Icon(
                      i <= current
                          ? Icons.check_circle
                          : Icons.radio_button_unchecked,
                      color: i <= current
                          ? AppColors.primaryContainer
                          : AppColors.outlineVariant,
                    ),
                    const SizedBox(width: 12),
                    Text(
                      steps[i].label,
                      style: i == current
                          ? AppText.labelLg.copyWith(color: AppColors.primary)
                          : AppText.bodyMd.copyWith(
                              color: i < current
                                  ? AppColors.onSurface
                                  : AppColors.textSecondary,
                            ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Visitante: pedidos só aparecem depois do login.
class _GuestOrders extends StatelessWidget {
  const _GuestOrders();

  @override
  Widget build(BuildContext context) {
    return AppCard(
      radius: AppSpacing.radiusLg,
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const Icon(
            Icons.receipt_long_outlined,
            size: 48,
            color: AppColors.primaryContainer,
          ),
          const SizedBox(height: 12),
          Text('Entre para ver seus pedidos', style: AppText.headlineSm),
          const SizedBox(height: 4),
          Text(
            'Seus pedidos ficam salvos na sua conta e você acompanha o '
            'status em tempo real.',
            textAlign: TextAlign.center,
            style: AppText.bodyMd.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.md),
          PillButton(
            label: 'Entrar ou criar conta',
            icon: Icons.login,
            onPressed: () => context.push(
              Uri(
                path: Routes.login,
                queryParameters: {'from': Routes.orders},
              ).toString(),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyOrders extends StatelessWidget {
  const _EmptyOrders();

  @override
  Widget build(BuildContext context) {
    return AppCard(
      radius: AppSpacing.radiusLg,
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: const BoxDecoration(
              color: AppColors.surfaceContainer,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.remove_shopping_cart_outlined,
              size: 40,
              color: AppColors.primaryContainer,
            ),
          ),
          const SizedBox(height: 12),
          Text('Nenhum pedido encontrado', style: AppText.headlineSm),
          const SizedBox(height: 4),
          Text(
            'Não encontramos compras nesta categoria no momento.',
            textAlign: TextAlign.center,
            style: AppText.bodyMd.copyWith(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _LocalCommerceCard extends StatelessWidget {
  const _LocalCommerceCard();

  @override
  Widget build(BuildContext context) {
    return AppCard(
      radius: AppSpacing.radiusLg,
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          const Row(
            children: [
              FeiraOnLogo(height: 24, showSlogan: false),
              SizedBox(width: AppSpacing.sm),
              Pill(label: 'Comércio Local'),
              Spacer(),
              Icon(Icons.handshake_outlined, color: AppColors.primary),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainer,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                ),
                child: const Icon(
                  Icons.local_mall,
                  size: 36,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Fortaleça Feira de Santana!',
                      style: AppText.headlineSm,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Compre diretamente de mercadores locais com entrega ágil '
                      'no mesmo dia em todos os bairros.',
                      style: AppText.bodySm.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          PillButton(
            label: 'Explorar Produtos da Cidade',
            icon: Icons.explore_outlined,
            height: 48,
            background: AppColors.primary,
            style: AppText.labelLg,
            shadow: AppShadows.md,
            onPressed: () => context.go(Routes.home),
          ),
        ],
      ),
    );
  }
}
