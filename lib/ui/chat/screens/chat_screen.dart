import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../data/providers.dart';
import '../../../domain/models/chat.dart';
import '../../../routing/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/net_image.dart';
import '../../core/widgets/ui_kit.dart';
import '../view_models/chat_view_models.dart';

/// Conversa entre cliente e loja.
///
/// - Pela página da loja ([storeId]): conversa do usuário logado com a
///   loja; ela é criada na primeira mensagem.
/// - Pela caixa de entrada ([chatId]): conversa já existente, do lado do
///   cliente ou da loja.
class ChatScreen extends ConsumerWidget {
  const ChatScreen({this.chatId, this.storeId, super.key})
    : assert(chatId != null || storeId != null);

  final String? chatId;
  final String? storeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Rota protegida: sempre há usuário (o router manda para o login).
    final uid = ref.watch(authStateProvider.select((s) => s.value?.uid));
    if (uid == null) {
      return const Scaffold(
        appBar: AppTopBar(title: 'Chat', showBack: true),
        body: Center(child: CircularProgressIndicator()),
      );
    }
    final ChatArgs args = (
      chatId: chatId ?? Chat.idFor(storeId!, uid),
      storeId: storeId,
    );
    return _ChatView(args: args, uid: uid);
  }
}

class _ChatView extends ConsumerStatefulWidget {
  const _ChatView({required this.args, required this.uid});

  final ChatArgs args;
  final String uid;

  @override
  ConsumerState<_ChatView> createState() => _ChatViewState();
}

class _ChatViewState extends ConsumerState<_ChatView> {
  final _input = TextEditingController();

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _input.text;
    if (ChatMessage.clean(text) == null) return;
    final error = await ref
        .read(chatViewModelProvider(widget.args).notifier)
        .send(text);
    if (!mounted) return;
    if (error != null) {
      showAppSnack(context, error);
    } else {
      _input.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final args = widget.args;
    final state = ref.watch(chatViewModelProvider(args));
    final chat = ref.watch(chatProvider(args.chatId)).value;
    final messages = ref.watch(chatMessagesProvider(args));

    // Antes da primeira mensagem, o cabeçalho vem da loja do catálogo.
    final store = args.storeId == null
        ? null
        : ref.watch(catalogStoreProvider(args.storeId!));
    final role = chat?.roleOf(widget.uid) ?? ChatRole.customer;
    final title = chat?.titleFor(role) ?? store?.name ?? 'Chat';
    final photo = chat?.photoFor(role) ?? store?.store.logoUrl;
    final storeIdForLink = chat?.storeId ?? args.storeId;

    return Scaffold(
      appBar: const AppTopBar(
        title: 'Chat',
        showBack: true,
        showNotifications: false,
      ),
      body: Column(
        children: [
          _Header(
            title: title,
            photo: photo,
            role: role,
            onOpenStore: role == ChatRole.customer && storeIdForLink != null
                ? () => context.push(Routes.store(storeIdForLink))
                : null,
          ),
          const Divider(height: 1, color: AppColors.borderSubtle),
          Expanded(
            child: messages.when(
              skipLoadingOnReload: true,
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Text(
                    '$error',
                    textAlign: TextAlign.center,
                    style: AppText.bodyMd.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ),
              data: (list) => list.isEmpty
                  ? _EmptyConversation(storeName: title, role: role)
                  : _MessageList(
                      messages: list,
                      uid: widget.uid,
                      // Veio o limite cheio: pode haver mais antigas.
                      canLoadOlder: list.length >= state.messageLimit,
                      onLoadOlder: ref
                          .read(chatViewModelProvider(args).notifier)
                          .loadOlder,
                    ),
            ),
          ),
          _Composer(
            controller: _input,
            sending: state.sending,
            onSend: _send,
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.title,
    required this.photo,
    required this.role,
    this.onOpenStore,
  });

  final String title;
  final String? photo;
  final ChatRole role;
  final VoidCallback? onOpenStore;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceCard,
      child: InkWell(
        onTap: onOpenStore,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.margin,
            vertical: 10,
          ),
          child: Row(
            children: [
              NetImage(
                url: photo,
                width: 40,
                height: 40,
                radius: 40,
                icon: role == ChatRole.customer
                    ? Icons.storefront
                    : Icons.person,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.labelLg,
                    ),
                    Text(
                      role == ChatRole.customer
                          ? 'Toque para ver a loja'
                          : 'Cliente da sua loja',
                      style: AppText.bodySm.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (onOpenStore != null)
                const Icon(
                  Icons.chevron_right,
                  color: AppColors.textSecondary,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyConversation extends StatelessWidget {
  const _EmptyConversation({required this.storeName, required this.role});

  final String storeName;
  final ChatRole role;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.chat_bubble_outline,
              size: 56,
              color: AppColors.primaryContainer,
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              role == ChatRole.customer
                  ? 'Fale com $storeName'
                  : 'Nenhuma mensagem ainda',
              textAlign: TextAlign.center,
              style: AppText.headlineSm,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Tire dúvidas sobre produtos, tamanhos, cores, estoque, '
              'entrega ou retirada. A loja responde por aqui.',
              textAlign: TextAlign.center,
              style: AppText.bodyMd.copyWith(color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

class _MessageList extends StatelessWidget {
  const _MessageList({
    required this.messages,
    required this.uid,
    required this.canLoadOlder,
    required this.onLoadOlder,
  });

  /// Da mais nova para a mais antiga (lista invertida: a mais nova embaixo).
  final List<ChatMessage> messages;
  final String uid;
  final bool canLoadOlder;
  final VoidCallback onLoadOlder;

  @override
  Widget build(BuildContext context) {
    final count = messages.length + (canLoadOlder ? 1 : 0);
    return ListView.builder(
      reverse: true,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.margin,
        vertical: AppSpacing.md,
      ),
      itemCount: count,
      itemBuilder: (context, i) {
        if (i == messages.length) {
          return Center(
            child: TextButton.icon(
              onPressed: onLoadOlder,
              icon: const Icon(Icons.history),
              label: const Text('Ver mensagens anteriores'),
            ),
          );
        }
        final message = messages[i];
        // Lista invertida: i + 1 é a mensagem anterior (mais antiga, acima)
        // e i - 1 a seguinte (mais nova, abaixo).
        final older = i + 1 < messages.length ? messages[i + 1] : null;
        final newer = i > 0 ? messages[i - 1] : null;
        final newDay =
            older == null || !sameChatDay(older.createdAt, message.createdAt);
        final grouped =
            older != null && !newDay && older.senderId == message.senderId;
        // A hora fica só na última de uma sequência do mesmo remetente no
        // mesmo minuto; pendente sempre mostra o relógio.
        final showTime =
            message.createdAt == null ||
            newer == null ||
            newer.senderId != message.senderId ||
            !_sameMinute(newer.createdAt, message.createdAt);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (newDay) _DaySeparator(label: chatDayLabel(message.createdAt)),
            Padding(
              padding: EdgeInsets.only(top: grouped ? 3 : 10),
              child: _Bubble(
                message: message,
                mine: message.senderId == uid,
                showTime: showTime,
              ),
            ),
          ],
        );
      },
    );
  }

  static bool _sameMinute(DateTime? a, DateTime? b) =>
      a != null &&
      b != null &&
      a.year == b.year &&
      a.month == b.month &&
      a.day == b.day &&
      a.hour == b.hour &&
      a.minute == b.minute;
}

/// "Hoje", "Ontem", "28 de novembro"... no meio da conversa.
class _DaySeparator extends StatelessWidget {
  const _DaySeparator({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md, bottom: 2),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.surfaceContainer,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            label,
            style: AppText.labelSm.copyWith(color: AppColors.onSurfaceVariant),
          ),
        ),
      ),
    );
  }
}

/// Balão só com o texto; hora e situação (relógio = enviando, check =
/// enviada) ficam embaixo, fora do balão.
class _Bubble extends StatelessWidget {
  const _Bubble({
    required this.message,
    required this.mine,
    required this.showTime,
  });

  final ChatMessage message;
  final bool mine;
  final bool showTime;

  @override
  Widget build(BuildContext context) {
    final created = message.createdAt;
    // Sem hora do servidor = ainda não chegou ao Firebase.
    final pending = created == null;
    const radius = Radius.circular(18);
    const tail = Radius.circular(6);

    return Column(
      crossAxisAlignment: mine
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.sizeOf(context).width * 0.75,
          ),
          child: AnimatedOpacity(
            opacity: pending ? 0.75 : 1,
            duration: const Duration(milliseconds: 200),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: mine ? AppColors.primaryContainer : AppColors.surfaceCard,
                borderRadius: BorderRadius.only(
                  topLeft: radius,
                  topRight: radius,
                  bottomLeft: mine ? radius : tail,
                  bottomRight: mine ? tail : radius,
                ),
                border: mine
                    ? null
                    : Border.all(color: AppColors.borderSubtle),
              ),
              child: SelectableText(
                message.text,
                style: AppText.bodyMd.copyWith(
                  height: 1.35,
                  color: mine ? Colors.white : AppColors.onSurface,
                ),
              ),
            ),
          ),
        ),
        if (showTime)
          Padding(
            padding: const EdgeInsets.only(top: 4, left: 4, right: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  created == null
                      ? 'Enviando'
                      : DateFormat('HH:mm').format(created),
                  style: AppText.labelSm.copyWith(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
                if (mine) ...[
                  const SizedBox(width: 4),
                  Icon(
                    pending ? Icons.schedule : Icons.check,
                    size: 14,
                    semanticLabel: pending ? 'Enviando' : 'Enviada',
                    color: pending
                        ? AppColors.textSecondary
                        : AppColors.primaryContainer,
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

class _Composer extends StatelessWidget {
  const _Composer({
    required this.controller,
    required this.sending,
    required this.onSend,
  });

  final TextEditingController controller;
  final bool sending;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceCard,
      child: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.margin,
            AppSpacing.sm,
            AppSpacing.sm,
            AppSpacing.sm,
          ),
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: AppColors.borderSubtle)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: TextField(
                  controller: controller,
                  minLines: 1,
                  maxLines: 4,
                  maxLength: ChatMessage.maxLength,
                  textCapitalization: TextCapitalization.sentences,
                  keyboardType: TextInputType.multiline,
                  style: AppText.bodyMd,
                  decoration: InputDecoration(
                    hintText: 'Escreva sua mensagem...',
                    counterText: '',
                    isDense: true,
                    filled: true,
                    fillColor: AppColors.surfaceContainerLow,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(
                        AppSpacing.radiusLg,
                      ),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              IconButton.filled(
                tooltip: 'Enviar',
                onPressed: sending ? null : onSend,
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.primaryContainer,
                  foregroundColor: Colors.white,
                ),
                icon: sending
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.send_rounded),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
