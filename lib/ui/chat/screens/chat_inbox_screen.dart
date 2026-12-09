import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../data/providers.dart';
import '../../../domain/models/chat.dart';
import '../../../routing/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/net_image.dart';
import '../../core/widgets/ui_kit.dart';
import '../view_models/chat_view_models.dart';

/// Aba "Chat": uma lista só com as conversas do usuário com as lojas e,
/// para o lojista, as dos clientes com a loja dele (marcadas "Cliente da
/// sua loja").
class ChatInboxScreen extends ConsumerWidget {
  const ChatInboxScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isGuest = ref.watch(authStateProvider.select((s) => s.value == null));

    return Scaffold(
      appBar: const AppTopBar(title: 'Chat'),
      body: isGuest
          ? EmptyState(
              icon: Icons.chat_bubble_outline,
              title: 'Entre para conversar com as lojas',
              message:
                  'Tire dúvidas sobre produtos, tamanhos, entrega e '
                  'retirada direto com o lojista, aqui no app.',
              actionLabel: 'Entrar ou criar conta',
              onAction: () => context.push(
                Uri(
                  path: Routes.login,
                  queryParameters: {'from': Routes.chat},
                ).toString(),
              ),
            )
          : const _Inbox(),
    );
  }
}

class _Inbox extends ConsumerWidget {
  const _Inbox();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final uid = ref.watch(authStateProvider.select((s) => s.value?.uid));
    final chats = ref.watch(inboxChatsProvider);

    return chats.when(
      // Enquanto tenta de novo, mantém a lista ou o erro na tela em vez de
      // piscar o carregando.
      skipLoadingOnReload: true,
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => EmptyState(
        icon: Icons.cloud_off,
        title: 'Não foi possível abrir o chat',
        message: '$error',
        actionLabel: 'Tentar novamente',
        onAction: () => ref
          ..invalidate(customerChatsProvider)
          ..invalidate(storeChatsProvider),
      ),
      data: (list) => list.isEmpty
          ? EmptyState(
              icon: Icons.chat_bubble_outline,
              title: 'Nenhuma conversa ainda',
              message:
                  'Abra a página de uma loja e toque em "Conversar" para '
                  'tirar suas dúvidas. Se você tem loja, as mensagens dos '
                  'clientes também aparecem aqui.',
              actionLabel: 'Ver lojas',
              onAction: () => context.go(Routes.stores),
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.margin,
                AppSpacing.md,
                AppSpacing.margin,
                AppSpacing.lg,
              ),
              itemCount: list.length,
              separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
              itemBuilder: (context, i) {
                final chat = list[i];
                return _ChatTile(
                  chat: chat,
                  role: chat.roleOf(uid ?? '') ?? ChatRole.customer,
                );
              },
            ),
    );
  }
}

class _ChatTile extends ConsumerWidget {
  const _ChatTile({required this.chat, required this.role});

  final Chat chat;

  /// Lado de quem está vendo (cliente ou loja).
  final ChatRole role;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final uid = ref.watch(authStateProvider.select((s) => s.value?.uid));
    final unread = chat.unreadFor(role);
    final mine = chat.lastSenderId == uid;

    return AppCard(
      padding: const EdgeInsets.all(12),
      color: unread > 0
          ? AppColors.secondaryFixed.withValues(alpha: 0.45)
          : AppColors.surfaceCard,
      onTap: () => context.push(Routes.chatConversation(chat.id)),
      child: Row(
        children: [
          NetImage(
            url: chat.photoFor(role),
            width: 48,
            height: 48,
            radius: 48,
            icon: role == ChatRole.customer
                ? Icons.storefront
                : Icons.person,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        chat.titleFor(role),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.labelLg.copyWith(
                          fontWeight: unread > 0
                              ? FontWeight.w700
                              : FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      chatTimeLabel(chat.lastMessageAt),
                      style: AppText.labelSm.copyWith(
                        color: unread > 0
                            ? AppColors.primaryContainer
                            : AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
                if (role == ChatRole.store)
                  Text(
                    'Cliente da sua loja',
                    style: AppText.labelSm.copyWith(
                      color: AppColors.secondary,
                    ),
                  ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        mine ? 'Você: ${chat.lastMessage}' : chat.lastMessage,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.bodySm.copyWith(
                          color: unread > 0
                              ? AppColors.onSurface
                              : AppColors.onSurfaceVariant,
                        ),
                      ),
                    ),
                    if (unread > 0) ...[
                      const SizedBox(width: AppSpacing.sm),
                      _UnreadBadge(count: unread),
                    ],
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

class _UnreadBadge extends StatelessWidget {
  const _UnreadBadge({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 20),
      height: 20,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.flagRed,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        count > 99 ? '99+' : '$count',
        style: AppText.labelSm.copyWith(
          color: Colors.white,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
