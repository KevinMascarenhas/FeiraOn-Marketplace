import 'package:feiraon/data/repositories/catalog_repository.dart';
import 'package:feiraon/domain/models/listings.dart';
import 'package:feiraon/domain/models/order.dart';
import 'package:feiraon/domain/models/store.dart';
import 'package:feiraon/ui/orders/view_models/orders_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 11, 20, 18);

  Order order({
    OrderStatus status = OrderStatus.pending,
    DeliveryType type = DeliveryType.delivery,
    int items = 1,
  }) => Order(
    id: 'abc123xyz',
    customerId: 'c1',
    customerName: 'Maria',
    storeId: 'esporte-cia',
    storeName: 'Esporte & Cia',
    items: [
      for (var i = 0; i < items; i++)
        OrderItem(
          productId: 'p$i',
          name: 'Produto $i',
          unitPriceCents: 1000,
          quantity: 2,
          imageUrl: 'https://img/$i.jpg',
        ),
    ],
    deliveryType: type,
    paymentMethod: PaymentMethod.pix,
    deliveryFeeCents: 500,
    status: status,
    createdAt: DateTime(2026, 11, 20, 14, 32),
  );

  test('converte o pedido no card de "Meus pedidos"', () {
    final catalog = CatalogRepository(
      stores: const [
        StoreListing(
          store: Store(id: 'esporte-cia', ownerId: 'u1', name: 'Esporte & Cia'),
          initials: 'EC',
          segment: '',
          neighborhood: 'Centro',
          distanceKm: 1,
          icon: 'sports_soccer',
        ),
      ],
    );
    final listing = orderToListing(order(items: 3), catalog, now: now);

    expect(listing.orderId, 'abc123xyz');
    expect(listing.number, '#ABC123');
    expect(listing.productId, 'p0');
    expect(listing.productName, 'Produto 0 + 2 itens');
    expect(listing.itemDetail, startsWith('6 unidades'));
    expect(listing.totalCents, 6500);
    expect(listing.dateLabel, 'Hoje às 14:32');
    expect(listing.storeIcon, 'sports_soccer');
    expect(listing.inProgress, isTrue);
    expect(listing.isPickup, isFalse);
  });

  test('retirada e entregue', () {
    final listing = orderToListing(
      order(status: OrderStatus.delivered, type: DeliveryType.pickup),
      CatalogRepository.empty(),
      now: now,
    );
    expect(listing.isPickup, isTrue);
    expect(listing.paymentConfirmed, isTrue);
    expect(listing.statusNote, 'Retirado com sucesso');
    expect(listing.storeIcon, 'storefront');
  });

  test('relativeDateLabel', () {
    expect(relativeDateLabel(null), 'Agora há pouco');
    expect(
      relativeDateLabel(DateTime(2026, 11, 19, 9, 5), now: now),
      'Ontem às 09:05',
    );
    expect(
      relativeDateLabel(DateTime(2026, 11, 2, 9, 5), now: now),
      '02/11 às 09:05',
    );
  });

  test('aba "Em andamento" exclui entregues e cancelados', () {
    final catalog = CatalogRepository.empty();
    final active = orderToListing(order(), catalog, now: now);
    final done = orderToListing(
      order(status: OrderStatus.canceled),
      catalog,
      now: now,
    );
    expect(OrdersTab.inProgress.matches(active), isTrue);
    expect(OrdersTab.inProgress.matches(done), isFalse);
    expect(OrdersTab.canceled.matches(done), isTrue);
  });
}
