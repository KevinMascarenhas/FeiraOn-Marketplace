import 'package:feiraon/domain/models/chat.dart';
import 'package:feiraon/ui/chat/view_models/chat_view_models.dart';
import 'package:flutter_test/flutter_test.dart';

Chat _chat(String id, {int customerUnread = 0, int storeUnread = 0}) => Chat(
  id: id,
  storeId: 'loja',
  storeName: 'Loja',
  sellerId: 'dono',
  customerId: 'cliente',
  customerName: 'Cliente',
  customerUnread: customerUnread,
  storeUnread: storeUnread,
);

void main() {
  test('selo da aba Chat soma o lado certo de cada conversa', () {
    final mine = [
      _chat('a', customerUnread: 2, storeUnread: 9),
      _chat('b', customerUnread: 1),
    ];
    final store = [_chat('c', customerUnread: 7, storeUnread: 4)];
    expect(unreadTotal(mine: mine, store: store), 7);
    expect(unreadTotal(mine: const [], store: const []), 0);
  });

  group('chatTimeLabel', () {
    final now = DateTime(2026, 12, 3, 10);

    test('hoje mostra a hora', () {
      expect(chatTimeLabel(DateTime(2026, 12, 3, 8, 5), now: now), '08:05');
    });

    test('ontem e dias anteriores', () {
      expect(chatTimeLabel(DateTime(2026, 12, 2, 23), now: now), 'Ontem');
      expect(chatTimeLabel(DateTime(2026, 11, 28, 9), now: now), '28/11');
    });

    test('sem hora do servidor ainda', () {
      expect(chatTimeLabel(null, now: now), 'Agora');
    });
  });
}
