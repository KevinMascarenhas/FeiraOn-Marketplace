import 'package:feiraon/data/repositories/catalog_repository.dart';
import 'package:feiraon/domain/models/address.dart';
import 'package:feiraon/domain/models/app_user.dart';
import 'package:feiraon/domain/models/cart_item.dart';
import 'package:feiraon/domain/models/listings.dart';
import 'package:feiraon/domain/models/order.dart';
import 'package:feiraon/domain/models/product.dart';
import 'package:feiraon/domain/models/store.dart';
import 'package:feiraon/ui/cart/view_models/cart_view_model.dart';
import 'package:feiraon/ui/checkout/view_models/checkout_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

Product _product(String id, String storeId, int price) => Product(
  id: id,
  storeId: storeId,
  storeName: 'Loja $storeId',
  categoryId: 'hortifruti',
  name: 'Produto $id',
  priceCents: price,
  stock: 10,
  imageUrls: ['https://img/$id.jpg'],
);

StoreListing _store(
  String id, {
  bool delivery = true,
  bool pickup = true,
  int fee = 0,
  int minOrder = 0,
}) => StoreListing(
  store: Store(
    id: id,
    ownerId: 'u-$id',
    name: 'Loja $id',
    offersDelivery: delivery,
    offersPickup: pickup,
    deliveryFeeCents: fee,
    minOrderCents: minOrder,
  ),
  initials: 'LJ',
  segment: '',
  neighborhood: 'Centro',
  distanceKm: 1,
);

void main() {
  const customer = AppUser(
    id: 'cliente-1',
    name: 'Maria',
    email: 'maria@email.com',
    phone: '75999999999',
  );
  const address = Address(
    id: 'casa',
    street: 'Rua A',
    number: '10',
    neighborhood: 'SIM',
  );

  final cart = CartState(
    items: [
      CartItem(product: _product('p1', 's1', 1000), quantity: 2),
      CartItem(product: _product('p2', 's2', 500), quantity: 1),
      CartItem(product: _product('p3', 's1', 250), quantity: 4),
    ],
  );

  group('groupCart', () {
    test('divide o carrinho em um pedido por loja, com a taxa de cada uma', () {
      final catalog = CatalogRepository(
        stores: [_store('s1', fee: 700), _store('s2', fee: 300)],
      );
      final groups = groupCart(cart, catalog, DeliveryType.delivery);

      expect(groups.map((g) => g.storeId), ['s1', 's2']);
      expect(groups[0].items.length, 2);
      expect(groups[0].subtotalCents, 3000);
      expect(groups[0].deliveryFeeCents, 700);
      expect(groups[0].totalCents, 3700);
      expect(groups[1].deliveryFeeCents, 300);
      expect(groups.every((g) => g.problem == null), isTrue);
    });

    test('retirada não cobra taxa de entrega', () {
      final catalog = CatalogRepository(stores: [_store('s1', fee: 700)]);
      final groups = groupCart(cart, catalog, DeliveryType.pickup);
      expect(groups.first.deliveryFeeCents, 0);
    });

    test('aponta loja que não entrega, não faz retirada ou pedido mínimo', () {
      final catalog = CatalogRepository(
        stores: [
          _store('s1', delivery: false),
          _store('s2', pickup: false, minOrder: 10000),
        ],
      );
      final delivery = groupCart(cart, catalog, DeliveryType.delivery);
      expect(delivery[0].problem, contains('não faz entregas'));
      expect(delivery[1].problem, contains('Pedido mínimo'));

      final pickup = groupCart(cart, catalog, DeliveryType.pickup);
      expect(pickup[1].problem, contains('não aceita retirada'));
    });
  });

  group('buildOrders', () {
    test('gera pedidos com foto dos itens e endereço só na entrega', () {
      final catalog = CatalogRepository(
        stores: [_store('s1', fee: 700), _store('s2')],
      );
      final groups = groupCart(cart, catalog, DeliveryType.delivery);
      final orders = buildOrders(
        groups: groups,
        customer: customer,
        deliveryType: DeliveryType.delivery,
        paymentMethod: PaymentMethod.cash,
        address: address,
        notes: '  troco para 50  ',
      );

      expect(orders.length, 2);
      final first = orders.first;
      expect(first.customerId, 'cliente-1');
      expect(first.customerPhone, '75999999999');
      expect(first.storeId, 's1');
      expect(first.items.first.unitPriceCents, 1000);
      expect(first.items.first.imageUrl, 'https://img/p1.jpg');
      expect(first.totalCents, 3700);
      expect(first.address?.street, 'Rua A');
      expect(first.notes, 'troco para 50');
      expect(first.toMap()['status'], 'pending');

      final pickup = buildOrders(
        groups: groupCart(cart, catalog, DeliveryType.pickup),
        customer: customer,
        deliveryType: DeliveryType.pickup,
        paymentMethod: PaymentMethod.pix,
        address: address,
      );
      expect(pickup.first.address, isNull);
      expect(pickup.first.notes, isNull);
    });
  });

  group('selectedAddress', () {
    const a = Address(id: 'a', street: 'R', number: '1', neighborhood: 'X');
    const b = Address(
      id: 'b',
      street: 'R',
      number: '2',
      neighborhood: 'Y',
      isDefault: true,
    );

    test('usa o escolhido, senão o padrão, senão o primeiro', () {
      expect(selectedAddress(const [], null), isNull);
      expect(selectedAddress(const [a, b], 'a')?.id, 'a');
      expect(selectedAddress(const [a, b], null)?.id, 'b');
      expect(selectedAddress(const [a], 'sumiu')?.id, 'a');
    });
  });
}
