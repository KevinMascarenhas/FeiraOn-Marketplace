import 'package:feiraon/domain/models/chat.dart';
import 'package:feiraon/ui/chat/view_models/chat_view_models.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

Chat _chat(
  String id, {
  int customerUnread = 0,
  int storeUnread = 0,
  DateTime? at,
}) => Chat(
  id: id,
  lastMessageAt: at,
  storeId: 'loja',
  storeName: 'Loja',
  sellerId: 'dono',
  customerId: 'cliente',
  customerName: 'Cliente',
  customerUnread: customerUnread,
  storeUnread: storeUnread,
);

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));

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

  group('caixa de entrada única', () {
    final old = _chat('antiga', at: DateTime(2026, 12, 1));
    final mid = _chat('meio', at: DateTime(2026, 12, 2));
    final recent = _chat('recente', at: DateTime(2026, 12, 3));
    final pending = _chat('enviando'); // sem hora do servidor ainda

    test('junta cliente e loja, da mais recente para a mais antiga', () {
      final merged = mergeInbox(
        AsyncData([old, recent]),
        AsyncData([mid, pending]),
      );
      expect(merged.value!.map((c) => c.id), [
        'enviando',
        'recente',
        'meio',
        'antiga',
      ]);
    });

    test('mostra o que já chegou mesmo com a outra lista carregando', () {
      final merged = mergeInbox(AsyncData([mid]), const AsyncLoading());
      expect(merged.value!.map((c) => c.id), ['meio']);
    });

    test('carregando só quando nenhuma lista chegou', () {
      final merged = mergeInbox(const AsyncLoading(), const AsyncLoading());
      expect(merged.isLoading, isTrue);
    });

    test('erro só quando nenhuma lista tem dados', () {
      final error = mergeInbox(
        AsyncError('índice', StackTrace.empty),
        const AsyncLoading(),
      );
      expect(error.hasError, isTrue);
      final partial = mergeInbox(
        AsyncError('índice', StackTrace.empty),
        AsyncData([old]),
      );
      expect(partial.value!.single.id, 'antiga');
    });
  });

  group('separador de dia da conversa', () {
    final now = DateTime(2026, 12, 3, 10);

    test('hoje, ontem e datas por extenso', () {
      expect(chatDayLabel(DateTime(2026, 12, 3, 0, 1), now: now), 'Hoje');
      expect(chatDayLabel(null, now: now), 'Hoje');
      expect(chatDayLabel(DateTime(2026, 12, 2, 23), now: now), 'Ontem');
      expect(
        chatDayLabel(DateTime(2026, 11, 28), now: now),
        '28 de novembro',
      );
      expect(
        chatDayLabel(DateTime(2025, 11, 28), now: now),
        '28 de novembro de 2025',
      );
    });

    test('mesmo dia ignora a hora; pendente conta como agora', () {
      expect(
        sameChatDay(DateTime(2026, 12, 3, 1), DateTime(2026, 12, 3, 23)),
        isTrue,
      );
      expect(
        sameChatDay(DateTime(2026, 12, 2, 23), DateTime(2026, 12, 3, 1)),
        isFalse,
      );
      expect(sameChatDay(null, DateTime(2026, 12, 3, 9), now: now), isTrue);
    });
  });
}
