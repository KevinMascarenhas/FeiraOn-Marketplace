import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../data/providers.dart';
import '../../../domain/models/app_notification.dart';
import '../../../routing/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/async_value_view.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/ui_kit.dart';
import '../../orders/view_models/orders_view_model.dart';
import '../view_models/notifications_view_model.dart';

/// Central de notificações: avisos de pedidos do cliente e do lojista e
/// alertas de preço dos favoritos.
class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Mantém o ViewModel vivo enquanto a tela estiver aberta.
    ref.watch(notificationsViewModelProvider);
    final isGuest = ref.watch(authStateProvider.select((s) => s.value == null));

    return Scaffold(
      appBar: const AppTopBar(
        title: 'Notificações',
        showBack: true,
        showNotifications: false,
      ),
      body: isGuest
          ? EmptyState(
              icon: Icons.notifications_none,
              title: 'Entre para ver suas notificações',
              message:
                  'Avisamos aqui quando seus pedidos mudarem de status '
                  'e quando um favorito baixar de preço.',
              actionLabel: 'Entrar ou criar conta',
              onAction: () => context.push(
                Uri(
                  path: Routes.login,
                  queryParameters: {'from': Routes.notifications},
                ).toString(),
              ),
            )
          : AsyncValueView<List<AppNotification>>(
              value: ref.watch(notificationsProvider),
              data: (notifications) => notifications.isEmpty
                  ? const EmptyState(
                      icon: Icons.notifications_none,
                      title: 'Nenhuma notificação por aqui',
                      message:
                          'Quando um pedido seu mudar de status ou um '
                          'favorito chegar ao preço do seu alerta, o aviso '
                          'aparece nesta tela.',
                    )
                  : _NotificationList(notifications: notifications),
            ),
    );
  }
}

class _NotificationList extends ConsumerWidget {
  const _NotificationList({required this.notifications});

  final List<AppNotification> notifications;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unread = ref.watch(unreadNotificationsProvider);
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.margin,
        AppSpacing.md,
        AppSpacing.margin,
        AppSpacing.lg,
      ),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                unread == 0
                    ? 'Tudo lido'
                    : unread == 1
                    ? '1 não lida'
                    : '$unread não lidas',
                style: AppText.labelMd.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ),
            if (unread > 0)
              TextButton(
                onPressed: () => _markAll(context, ref),
                child: const Text('Marcar todas como lidas'),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        for (final notification in notifications) ...[
          _NotificationTile(
            notification: notification,
            onTap: () => _open(context, ref, notification),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
      ],
    );
  }

  Future<void> _markAll(BuildContext context, WidgetRef ref) async {
    final error = await ref
        .read(notificationsViewModelProvider.notifier)
        .markAllRead();
    if (error != null && context.mounted) showAppSnack(context, error);
  }

  /// Marca como lido e abre a lista de pedidos certa (ou o produto, no
  /// alerta de preço).
  Future<void> _open(
    BuildContext context,
    WidgetRef ref,
    AppNotification notification,
  ) async {
    await ref
        .read(notificationsViewModelProvider.notifier)
        .markRead(notification);
    if (!context.mounted) return;
    switch (notification.target) {
      case NotificationTarget.customer:
        context.go(Routes.orders);
      case NotificationTarget.seller:
        await context.push(Routes.sellerOrders);
      case NotificationTarget.priceAlert:
        if (notification.productId.isEmpty) return;
        await context.push(Routes.product(notification.productId));
    }
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({required this.notification, required this.onTap});

  final AppNotification notification;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final unread = !notification.read;
    final (Color color, IconData icon) = switch (notification.target) {
      NotificationTarget.customer => (AppColors.flagGreen, Icons.receipt_long),
      NotificationTarget.seller => (AppColors.flagRed, Icons.storefront),
      NotificationTarget.priceAlert => (
        AppColors.flagGreen,
        Icons.trending_down,
      ),
    };
    return AppCard(
      color: unread
          ? AppColors.secondaryFixed.withValues(alpha: 0.45)
          : AppColors.surfaceCard,
      padding: const EdgeInsets.all(14),
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              color: AppColors.onPrimary,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  notification.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.labelLg.copyWith(
                    fontWeight: unread ? FontWeight.w700 : FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  notification.body,
                  style: AppText.bodySm.copyWith(
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  relativeDateLabel(notification.createdAt),
                  style: AppText.labelSm.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          if (unread)
            Container(
              width: 10,
              height: 10,
              margin: const EdgeInsets.only(left: AppSpacing.sm, top: 4),
              decoration: const BoxDecoration(
                color: AppColors.flagRed,
                shape: BoxShape.circle,
              ),
            ),
        ],
      ),
    );
  }
}
