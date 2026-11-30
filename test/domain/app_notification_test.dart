import 'package:feiraon/domain/models/app_notification.dart';
import 'package:feiraon/domain/models/order.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const order = Order(
    id: 'abc123xyz',
    customerId: 'c1',
    customerName: 'Maria',
    storeId: 'esporte-cia',
    storeName: 'Esporte & Cia',
    items: [
      OrderItem(
        productId: 'p1',
        name: 'Tênis',
        unitPriceCents: 1000,
        quantity: 2,
      ),
    ],
    deliveryType: DeliveryType.delivery,
    paymentMethod: PaymentMethod.pix,
    deliveryFeeCents: 500,
  );

  group('AppNotification', () {
    test('pedido novo avisa o lojista com número, itens e total', () {
      final n = AppNotification.newOrder('abc123xyz', order);
      expect(n.target, NotificationTarget.seller);
      expect(n.title, 'Novo pedido #ABC123');
      expect(n.body, contains('Maria pediu 2 itens'));
      expect(n.body, contains('25,00'));
      expect(n.read, isFalse);
    });

    test('mudança de status avisa o cliente', () {
      final n = AppNotification.statusChanged(
        order,
        OrderStatus.outForDelivery,
      );
      expect(n.target, NotificationTarget.customer);
      expect(n.orderId, 'abc123xyz');
      expect(n.title, 'Pedido #ABC123: Saiu para entrega');
      expect(n.body, startsWith('Esporte & Cia:'));
    });

    test('ida e volta pelo mapa do Firestore', () {
      final n = AppNotification.canceledByCustomer('abc123xyz');
      final back = AppNotification.fromMap('n1', {
        ...n.toMap(),
        'createdAt': DateTime(2026, 11, 29, 10),
      });
      expect(back.id, 'n1');
      expect(back.title, n.title);
      expect(back.target, NotificationTarget.seller);
      expect(back.read, isFalse);
      expect(back.createdAt, DateTime(2026, 11, 29, 10));
    });
  });
}
