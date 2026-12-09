/// Lado da conversa: o cliente ou a loja (o dono dela responde).
enum ChatRole { customer, store }

/// Conversa entre um cliente e uma loja (`chats/{storeId}_{customerId}`).
///
/// Uma conversa por par cliente-loja: o id é fixo ([Chat.idFor]), então
/// abrir o chat pela página da loja sempre cai na mesma conversa, sem
/// precisar de query para achar.
///
/// O documento guarda o resumo para a caixa de entrada (última mensagem e
/// não lidas de cada lado), assim a lista de conversas lê um documento por
/// conversa, sem abrir as mensagens (plano Spark: poucas leituras).
class Chat {
  const Chat({
    required this.id,
    required this.storeId,
    required this.storeName,
    required this.sellerId,
    required this.customerId,
    required this.customerName,
    this.storeLogoUrl,
    this.customerPhotoUrl,
    this.lastMessage = '',
    this.lastSenderId = '',
    this.lastMessageAt,
    this.customerUnread = 0,
    this.storeUnread = 0,
  });

  final String id;
  final String storeId;
  final String storeName;
  final String? storeLogoUrl;

  /// Dono da loja (`stores/{id}.ownerId`): quem responde pela loja. Fica
  /// no documento para as regras e a lista do lojista não precisarem ler
  /// a loja.
  final String sellerId;
  final String customerId;
  final String customerName;
  final String? customerPhotoUrl;

  /// Começo da última mensagem (ver [ChatMessage.preview]).
  final String lastMessage;
  final String lastSenderId;
  final DateTime? lastMessageAt;

  /// Mensagens que o cliente / a loja ainda não viram.
  final int customerUnread;
  final int storeUnread;

  /// Id da conversa do cliente [customerId] com a loja [storeId].
  static String idFor(String storeId, String customerId) =>
      '${storeId}_$customerId';

  /// Lado de [userId] nesta conversa (`null` = não participa).
  ChatRole? roleOf(String userId) {
    if (userId == customerId) return ChatRole.customer;
    if (userId == sellerId) return ChatRole.store;
    return null;
  }

  int unreadFor(ChatRole role) =>
      role == ChatRole.customer ? customerUnread : storeUnread;

  /// Nome de quem está do outro lado, para quem vê pelo lado [role].
  String titleFor(ChatRole role) =>
      role == ChatRole.customer ? storeName : customerName;

  /// Foto de quem está do outro lado.
  String? photoFor(ChatRole role) =>
      role == ChatRole.customer ? storeLogoUrl : customerPhotoUrl;

  factory Chat.fromMap(String id, Map<String, dynamic> map) => Chat(
    id: id,
    storeId: map['storeId'] as String? ?? '',
    storeName: map['storeName'] as String? ?? 'Loja',
    storeLogoUrl: map['storeLogoUrl'] as String?,
    sellerId: map['sellerId'] as String? ?? '',
    customerId: map['customerId'] as String? ?? '',
    customerName: map['customerName'] as String? ?? 'Cliente',
    customerPhotoUrl: map['customerPhotoUrl'] as String?,
    lastMessage: map['lastMessage'] as String? ?? '',
    lastSenderId: map['lastSenderId'] as String? ?? '',
    lastMessageAt: map['lastMessageAt'] as DateTime?,
    customerUnread: (map['customerUnread'] as num?)?.toInt() ?? 0,
    storeUnread: (map['storeUnread'] as num?)?.toInt() ?? 0,
  );

  /// Campos de identificação gravados quando a conversa é criada (a
  /// primeira mensagem). `lastMessageAt` vem do servidor (repositório).
  Map<String, dynamic> toCreateMap() => {
    'storeId': storeId,
    'storeName': storeName,
    'storeLogoUrl': storeLogoUrl,
    'sellerId': sellerId,
    'customerId': customerId,
    'customerName': customerName,
    'customerPhotoUrl': customerPhotoUrl,
  };
}

/// Mensagem de texto (`chats/{chatId}/messages/{id}`).
///
/// Só texto: sem Cloud Storage no plano Spark, e foto em base64 por
/// mensagem gastaria a cota de armazenamento do Firestore.
class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.senderId,
    required this.text,
    this.createdAt,
  });

  final String id;
  final String senderId;
  final String text;

  /// `null` enquanto o servidor não confirma (mensagem acabou de sair).
  final DateTime? createdAt;

  /// Limite de uma mensagem (as regras do Firestore conferem o mesmo).
  static const maxLength = 1000;

  /// Tamanho do resumo guardado na conversa.
  static const previewLength = 120;

  factory ChatMessage.fromMap(String id, Map<String, dynamic> map) =>
      ChatMessage(
        id: id,
        senderId: map['senderId'] as String? ?? '',
        text: map['text'] as String? ?? '',
        createdAt: map['createdAt'] as DateTime?,
      );

  /// Texto pronto para enviar: sem espaços nas pontas e sem linhas em
  /// branco repetidas. `null` = mensagem vazia (não envia).
  static String? clean(String input) {
    final text = input.trim().replaceAll(RegExp(r'\n{3,}'), '\n\n');
    return text.isEmpty ? null : text;
  }

  /// Começo da mensagem numa linha, para a caixa de entrada.
  static String preview(String text) {
    final line = text.replaceAll(RegExp(r'\s+'), ' ').trim();
    return line.length <= previewLength
        ? line
        : '${line.substring(0, previewLength - 1)}…';
  }
}
