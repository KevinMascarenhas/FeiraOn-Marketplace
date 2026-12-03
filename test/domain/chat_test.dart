import 'package:feiraon/domain/models/chat.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const chat = Chat(
    id: 'king-modas_cliente1',
    storeId: 'king-modas',
    storeName: 'King Modas',
    storeLogoUrl: 'https://exemplo.com/logo.png',
    sellerId: 'dono1',
    customerId: 'cliente1',
    customerName: 'Maria',
    customerUnread: 2,
    storeUnread: 5,
  );

  group('Chat', () {
    test('id fixo por cliente e loja', () {
      expect(Chat.idFor('king-modas', 'cliente1'), 'king-modas_cliente1');
    });

    test('reconhece o lado de cada participante', () {
      expect(chat.roleOf('cliente1'), ChatRole.customer);
      expect(chat.roleOf('dono1'), ChatRole.store);
      expect(chat.roleOf('outra-pessoa'), isNull);
    });

    test('mostra o outro lado e as não lidas de quem vê', () {
      expect(chat.titleFor(ChatRole.customer), 'King Modas');
      expect(chat.titleFor(ChatRole.store), 'Maria');
      expect(chat.photoFor(ChatRole.customer), 'https://exemplo.com/logo.png');
      expect(chat.unreadFor(ChatRole.customer), 2);
      expect(chat.unreadFor(ChatRole.store), 5);
    });

    test('lê do Firestore com valores padrão', () {
      final read = Chat.fromMap('x_y', const {
        'storeId': 'x',
        'customerId': 'y',
        'sellerId': 'z',
        'storeUnread': 3,
      });
      expect(read.storeName, 'Loja');
      expect(read.customerName, 'Cliente');
      expect(read.storeUnread, 3);
      expect(read.customerUnread, 0);
      expect(read.lastMessage, isEmpty);
    });

    test('dados de criação não levam resumo nem contadores', () {
      final map = chat.toCreateMap();
      expect(map['customerId'], 'cliente1');
      expect(map['sellerId'], 'dono1');
      expect(map.containsKey('lastMessage'), isFalse);
      expect(map.containsKey('storeUnread'), isFalse);
    });
  });

  group('ChatMessage', () {
    test('limpa o texto antes de enviar', () {
      expect(ChatMessage.clean('   '), isNull);
      expect(ChatMessage.clean('  Oi, tem tamanho 42?  '), 'Oi, tem tamanho 42?');
      expect(ChatMessage.clean('a\n\n\n\nb'), 'a\n\nb');
    });

    test('resumo numa linha e cortado', () {
      expect(ChatMessage.preview('Oi\ntudo   bem?'), 'Oi tudo bem?');
      final long = ChatMessage.preview('a' * 300);
      expect(long.length, ChatMessage.previewLength);
      expect(long.endsWith('…'), isTrue);
    });
  });
}
