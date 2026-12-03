import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/models/chat.dart';
import '../../utils/app_exception.dart';
import '../services/firestore_service.dart';

/// Chat entre cliente e loja (`chats/{storeId}_{customerId}` e
/// `chats/{id}/messages`).
///
/// Feito para caber no plano gratuito (Spark), sem Cloud Functions:
/// - enviar = 1 batch com 2 gravações (mensagem + resumo da conversa);
/// - a caixa de entrada lê só os resumos ([inboxLimit] conversas);
/// - a conversa aberta escuta só as últimas mensagens ([messagesPage] por
///   vez; "ver anteriores" aumenta o limite);
/// - marcar como lida só grava quando há não lidas.
class ChatRepository {
  ChatRepository(this._firestore);

  final FirestoreService _firestore;

  /// Conversas mais recentes listadas na caixa de entrada.
  static const inboxLimit = 30;

  /// Mensagens carregadas por vez na conversa.
  static const messagesPage = 40;

  CollectionReference<Map<String, dynamic>> get _chats =>
      _firestore.collection(FirestorePaths.chats);

  CollectionReference<Map<String, dynamic>> _messages(String chatId) =>
      _firestore.collection(FirestorePaths.chatMessages(chatId));

  /// Resumo da conversa (`null` enquanto ninguém mandou mensagem).
  Stream<Chat?> watchChat(String chatId) => _chats
      .doc(chatId)
      .snapshots()
      .map((doc) => doc.exists ? _firestore.fromDoc(doc, Chat.fromMap) : null)
      .transform(_friendlyErrors<Chat?>());

  /// Conversas do cliente com as lojas, da mais recente para a mais antiga.
  Stream<List<Chat>> watchCustomerChats(String customerId) => _chats
      .where('customerId', isEqualTo: customerId)
      .orderBy('lastMessageAt', descending: true)
      .limit(inboxLimit)
      .snapshots()
      .map((s) => _firestore.fromQuery(s, Chat.fromMap))
      .transform(_friendlyErrors<List<Chat>>());

  /// Conversas dos clientes com a loja do lojista [sellerId].
  Stream<List<Chat>> watchStoreChats(String sellerId) => _chats
      .where('sellerId', isEqualTo: sellerId)
      .orderBy('lastMessageAt', descending: true)
      .limit(inboxLimit)
      .snapshots()
      .map((s) => _firestore.fromQuery(s, Chat.fromMap))
      .transform(_friendlyErrors<List<Chat>>());

  /// As [limit] mensagens mais recentes, da mais nova para a mais antiga
  /// (a tela usa uma lista invertida).
  Stream<List<ChatMessage>> watchMessages(String chatId, {required int limit}) =>
      _messages(chatId)
          .orderBy('createdAt', descending: true)
          .limit(limit)
          .snapshots()
          .map((s) => _firestore.fromQuery(s, ChatMessage.fromMap))
          .transform(_friendlyErrors<List<ChatMessage>>());

  /// Envia [text] de [senderId] pelo lado [role].
  ///
  /// [isNew] = primeira mensagem: o resumo da conversa é criado junto (só o
  /// cliente começa conversa, pela página da loja).
  Future<void> send({
    required Chat chat,
    required bool isNew,
    required ChatRole role,
    required String senderId,
    required String text,
  }) async {
    final chatRef = _chats.doc(chat.id);
    final summary = <String, dynamic>{
      'lastMessage': ChatMessage.preview(text),
      'lastSenderId': senderId,
      'lastMessageAt': FieldValue.serverTimestamp(),
    };
    try {
      final batch = _firestore.db.batch();
      if (isNew) {
        batch.set(chatRef, {
          ...chat.toCreateMap(),
          ...summary,
          'customerUnread': 0,
          'storeUnread': 1,
        });
      } else {
        batch.update(chatRef, {
          ...summary,
          // Quem envia já viu tudo; o outro lado ganha +1 não lida.
          if (role == ChatRole.customer) ...{
            'customerUnread': 0,
            'storeUnread': FieldValue.increment(1),
          } else ...{
            'storeUnread': 0,
            'customerUnread': FieldValue.increment(1),
          },
        });
      }
      batch.set(_messages(chat.id).doc(), {
        'senderId': senderId,
        'text': text,
        'createdAt': FieldValue.serverTimestamp(),
      });
      await batch.commit();
    } on FirebaseException catch (e) {
      throw AppException(
        e.code == 'permission-denied'
            ? 'Você não tem permissão para enviar mensagens nesta conversa.'
            : 'Não foi possível enviar a mensagem. Verifique sua conexão.',
      );
    }
  }

  /// Zera as não lidas do lado [role] (só chamar quando houver alguma).
  Future<void> markRead(String chatId, ChatRole role) async {
    try {
      await _chats.doc(chatId).update({
        role == ChatRole.customer ? 'customerUnread' : 'storeUnread': 0,
      });
    } on FirebaseException {
      // Não atrapalha a conversa: tenta de novo na próxima mensagem.
    }
  }

  /// Troca o erro técnico do Firestore por uma mensagem em português.
  static StreamTransformer<T, T> _friendlyErrors<T>() =>
      StreamTransformer<T, T>.fromHandlers(
        handleError: (error, stack, sink) =>
            sink.addError(friendlyError(error), stack),
      );

  /// Mensagem para os erros de leitura do chat.
  ///
  /// `failed-precondition` aparece logo depois de publicar os índices,
  /// enquanto o Firebase ainda está criando (leva alguns minutos).
  static AppException friendlyError(Object error) {
    if (error is AppException) return error;
    final code = error is FirebaseException ? error.code : null;
    return AppException(switch (code) {
      'failed-precondition' =>
        'O chat ainda está sendo preparado no servidor. Tente de novo em '
            'alguns minutos.',
      'permission-denied' => 'Você não tem permissão para ver esta conversa.',
      _ => 'Não foi possível carregar o chat. Verifique sua conexão.',
    });
  }
}
