import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../data/providers.dart';
import '../../../data/repositories/chat_repository.dart';
import '../../../domain/models/chat.dart';
import '../../../utils/app_exception.dart';

// =============================================================
// Caixa de entrada (aba "Chat")
// =============================================================

/// Conversas do usuário logado com as lojas (vazio para visitantes).
///
/// Estado global (sem autoDispose): a aba "Chat" mostra o total de não
/// lidas em qualquer tela.
final customerChatsProvider = StreamProvider<List<Chat>>((ref) {
  final uid = ref.watch(authStateProvider.select((s) => s.value?.uid));
  if (uid == null) return Stream.value(const []);
  return ref.watch(chatRepositoryProvider).watchCustomerChats(uid);
});

/// Conversas dos clientes com a loja do lojista logado (vazio para quem
/// não tem loja).
final storeChatsProvider = StreamProvider<List<Chat>>((ref) {
  final sellerId = ref.watch(
    currentUserProvider.select((value) {
      final user = value.value;
      return user != null && user.isSeller && user.storeId != null
          ? user.id
          : null;
    }),
  );
  if (sellerId == null) return Stream.value(const []);
  return ref.watch(chatRepositoryProvider).watchStoreChats(sellerId);
});

/// Total de mensagens não lidas (selo da aba "Chat").
final unreadChatsProvider = Provider<int>((ref) {
  final mine = ref.watch(customerChatsProvider).value ?? const <Chat>[];
  final store = ref.watch(storeChatsProvider).value ?? const <Chat>[];
  return unreadTotal(mine: mine, store: store);
});

/// Soma das não lidas: das conversas como cliente e das da loja.
int unreadTotal({required List<Chat> mine, required List<Chat> store}) =>
    mine.fold(0, (sum, c) => sum + c.customerUnread) +
    store.fold(0, (sum, c) => sum + c.storeUnread);

/// Hora da última mensagem na caixa de entrada: "14:32" (hoje), "Ontem"
/// ou "12/11".
String chatTimeLabel(DateTime? date, {DateTime? now}) {
  if (date == null) return 'Agora';
  final today = now ?? DateTime.now();
  final day = DateTime(date.year, date.month, date.day);
  final days = DateTime(today.year, today.month, today.day).difference(day);
  if (days.inDays == 0) return DateFormat('HH:mm').format(date);
  if (days.inDays == 1) return 'Ontem';
  return DateFormat('dd/MM').format(date);
}

/// Separador de dia na conversa: "Hoje", "Ontem", "28 de novembro" ou,
/// em outro ano, "28 de novembro de 2025". Sem hora do servidor ainda
/// (mensagem saindo) conta como hoje.
String chatDayLabel(DateTime? date, {DateTime? now}) {
  final today = now ?? DateTime.now();
  final day = date ?? today;
  final days = DateTime(today.year, today.month, today.day)
      .difference(DateTime(day.year, day.month, day.day))
      .inDays;
  if (days == 0) return 'Hoje';
  if (days == 1) return 'Ontem';
  return day.year == today.year
      ? DateFormat("d 'de' MMMM", 'pt_BR').format(day)
      : DateFormat("d 'de' MMMM 'de' y", 'pt_BR').format(day);
}

/// Mesmo dia do calendário (`null` = agora, mensagem saindo).
bool sameChatDay(DateTime? a, DateTime? b, {DateTime? now}) {
  final x = a ?? now ?? DateTime.now();
  final y = b ?? now ?? DateTime.now();
  return x.year == y.year && x.month == y.month && x.day == y.day;
}

/// Caixa de entrada única: as conversas como cliente e as da loja do
/// lojista juntas, da mais recente para a mais antiga.
///
/// Mostra o que já chegou mesmo se uma das duas listas ainda estiver
/// carregando; o erro só aparece quando nenhuma das duas tem dados.
final inboxChatsProvider = Provider<AsyncValue<List<Chat>>>(
  (ref) => mergeInbox(
    ref.watch(customerChatsProvider),
    ref.watch(storeChatsProvider),
  ),
);

/// Junta as duas listas da caixa de entrada (ver [inboxChatsProvider]).
AsyncValue<List<Chat>> mergeInbox(
  AsyncValue<List<Chat>> mine,
  AsyncValue<List<Chat>> store,
) {
  if (!mine.hasValue && !store.hasValue) {
    final failed = mine.hasError ? mine : (store.hasError ? store : null);
    if (failed != null) {
      return AsyncError(failed.error!, failed.stackTrace ?? StackTrace.empty);
    }
    return const AsyncLoading();
  }
  final chats = [...?mine.value, ...?store.value]
    ..sort((a, b) {
      // Sem hora do servidor ainda = acabou de chegar: vai para o topo.
      final at = a.lastMessageAt, bt = b.lastMessageAt;
      if (at == null) return bt == null ? 0 : -1;
      if (bt == null) return 1;
      return bt.compareTo(at);
    });
  return AsyncData(chats);
}

// =============================================================
// Conversa
// =============================================================

/// Conversa aberta: id fixo e, quando aberta pela página da loja, a loja
/// (usada para criar a conversa na primeira mensagem).
typedef ChatArgs = ({String chatId, String? storeId});

/// Resumo da conversa (`null` antes da primeira mensagem).
final chatProvider = StreamProvider.autoDispose.family<Chat?, String>(
  (ref, chatId) => ref.watch(chatRepositoryProvider).watchChat(chatId),
);

class ChatState {
  const ChatState({
    this.messageLimit = ChatRepository.messagesPage,
    this.sending = false,
  });

  /// Quantas mensagens recentes ficam carregadas.
  final int messageLimit;
  final bool sending;

  ChatState copyWith({int? messageLimit, bool? sending}) => ChatState(
    messageLimit: messageLimit ?? this.messageLimit,
    sending: sending ?? this.sending,
  );
}

class ChatViewModel extends Notifier<ChatState> {
  ChatViewModel(this.args);

  final ChatArgs args;
  bool _marking = false;

  @override
  ChatState build() {
    // Enquanto a conversa está aberta, o que chega já conta como lido.
    ref.listen<AsyncValue<Chat?>>(
      chatProvider(args.chatId),
      (_, next) => _markRead(next.value),
      fireImmediately: true,
    );
    return const ChatState();
  }

  String? get _uid => ref.read(authStateProvider).value?.uid;

  /// Zera as não lidas do meu lado (só grava se houver alguma).
  Future<void> _markRead(Chat? chat) async {
    final uid = _uid;
    if (chat == null || uid == null || _marking) return;
    final role = chat.roleOf(uid);
    if (role == null || chat.unreadFor(role) == 0) return;
    _marking = true;
    try {
      await ref.read(chatRepositoryProvider).markRead(chat.id, role);
    } finally {
      _marking = false;
    }
  }

  /// "Ver mensagens anteriores".
  void loadOlder() => state = state.copyWith(
    messageLimit: state.messageLimit + ChatRepository.messagesPage,
  );

  /// Envia a mensagem. Devolve o erro para mostrar, ou `null` se deu certo
  /// (ou se o texto estava vazio).
  Future<String?> send(String input) async {
    final text = ChatMessage.clean(input);
    if (text == null || state.sending) return null;
    if (text.length > ChatMessage.maxLength) {
      return 'A mensagem passou de ${ChatMessage.maxLength} caracteres.';
    }
    final uid = _uid;
    if (uid == null) return 'Entre na sua conta para conversar.';

    final existing = ref.read(chatProvider(args.chatId)).value;
    final Chat chat;
    final ChatRole role;
    if (existing != null) {
      final myRole = existing.roleOf(uid);
      if (myRole == null) return 'Você não participa desta conversa.';
      chat = existing;
      role = myRole;
    } else {
      // Primeira mensagem: o cliente começa a conversa pela página da loja.
      final storeId = args.storeId;
      final store = storeId == null
          ? null
          : ref.read(catalogRepositoryProvider).storeById(storeId);
      if (store == null) return 'Loja não encontrada.';
      if (store.store.ownerId == uid) {
        return 'Esta é a sua loja. As conversas dos clientes ficam na aba '
            'Chat.';
      }
      final user = ref.read(currentUserProvider).value;
      final name = user?.name.trim() ?? '';
      chat = Chat(
        id: args.chatId,
        storeId: store.id,
        storeName: store.name,
        storeLogoUrl: store.store.logoUrl,
        sellerId: store.store.ownerId,
        customerId: uid,
        customerName: name.isEmpty ? 'Cliente' : name,
        customerPhotoUrl: user?.photoUrl,
      );
      role = ChatRole.customer;
    }

    state = state.copyWith(sending: true);
    try {
      await ref
          .read(chatRepositoryProvider)
          .send(
            chat: chat,
            isNew: existing == null,
            role: role,
            senderId: uid,
            text: text,
          );
      return null;
    } on AppException catch (e) {
      return e.message;
    } finally {
      if (ref.mounted) state = state.copyWith(sending: false);
    }
  }
}

final chatViewModelProvider = NotifierProvider.autoDispose
    .family<ChatViewModel, ChatState, ChatArgs>(ChatViewModel.new);

/// Últimas mensagens da conversa, da mais nova para a mais antiga.
final chatMessagesProvider = StreamProvider.autoDispose
    .family<List<ChatMessage>, ChatArgs>((ref, args) {
      final limit = ref.watch(
        chatViewModelProvider(args).select((s) => s.messageLimit),
      );
      return ref
          .watch(chatRepositoryProvider)
          .watchMessages(args.chatId, limit: limit);
    });
