import 'package:feiraon/domain/models/offer.dart';
import 'package:feiraon/domain/models/order.dart';
import 'package:feiraon/domain/models/product.dart';
import 'package:feiraon/domain/models/store_legal.dart';
import 'package:feiraon/ui/seller/view_models/seller_view_models.dart';
import 'package:flutter_test/flutter_test.dart';

Order _order(
  OrderStatus status, {
  DeliveryType type = DeliveryType.delivery,
  DateTime? createdAt,
  int price = 1000,
}) => Order(
  id: 'o-${status.name}',
  customerId: 'c1',
  customerName: 'Maria',
  storeId: 's1',
  storeName: 'Loja',
  items: [
    OrderItem(productId: 'p1', name: 'X', unitPriceCents: price, quantity: 1),
  ],
  deliveryType: type,
  paymentMethod: PaymentMethod.pix,
  status: status,
  createdAt: createdAt,
);

const _product = Product(
  id: 'p1',
  storeId: 's1',
  storeName: 'Loja',
  categoryId: 'moda',
  name: 'Camisa',
  priceCents: 5000,
  stock: 3,
);

void main() {
  group('nextStatuses (ciclo do pedido)', () {
    test('segue o fluxo da loja', () {
      expect(nextStatuses(_order(OrderStatus.pending)), [
        OrderStatus.confirmed,
        OrderStatus.canceled,
      ]);
      expect(nextStatuses(_order(OrderStatus.confirmed)), [
        OrderStatus.preparing,
        OrderStatus.canceled,
      ]);
      expect(nextStatuses(_order(OrderStatus.preparing)), [
        OrderStatus.outForDelivery,
      ]);
      expect(
        nextStatuses(_order(OrderStatus.preparing, type: DeliveryType.pickup)),
        [OrderStatus.readyForPickup],
      );
      // "Entregue" é confirmado pelo cliente, não pela loja.
      expect(nextStatuses(_order(OrderStatus.outForDelivery)), isEmpty);
      expect(nextStatuses(_order(OrderStatus.readyForPickup)), isEmpty);
      expect(nextStatuses(_order(OrderStatus.delivered)), isEmpty);
      expect(nextStatuses(_order(OrderStatus.canceled)), isEmpty);
    });
  });

  group('validateProductForm', () {
    ProductForm form({
      String name = 'Camisa',
      String price = '49,90',
      String stock = '3',
      String? categoryId = 'moda',
      List<String> photos = const ['https://img.com/1.jpg'],
    }) => ProductForm(
      name: name,
      description: '',
      price: price,
      stock: stock,
      categoryId: categoryId,
      unit: ProductUnit.unit,
      isActive: true,
      imageUrls: photos,
    );

    test('aceita produto completo', () {
      expect(validateProductForm(form()), isNull);
    });

    test('recusa dados faltando', () {
      expect(validateProductForm(form(name: 'a')), isNotNull);
      expect(validateProductForm(form(price: '0')), isNotNull);
      expect(validateProductForm(form(price: 'abc')), isNotNull);
      expect(validateProductForm(form(categoryId: null)), isNotNull);
      expect(validateProductForm(form(stock: '-1')), isNotNull);
      expect(validateProductForm(form(photos: const [])), contains('foto'));
      expect(
        validateProductForm(form(photos: const ['foto.jpg'])),
        contains('link'),
      );
    });
  });

  test('isValidImageUrl', () {
    expect(isValidImageUrl('https://i.imgur.com/abc.jpg'), isTrue);
    expect(isValidImageUrl('ftp://x.com/a.jpg'), isFalse);
    expect(isValidImageUrl('abc'), isFalse);
  });

  test('parseSizes limpa espaços e repetições', () {
    expect(parseSizes('P, M,,G ; M'), ['P', 'M', 'G']);
    expect(parseSizes(''), isEmpty);
  });

  group('validateOfferForm', () {
    final start = DateTime(2026, 11, 20);
    OfferForm form({String price = '39,90', DateTime? end}) => OfferForm(
      productId: 'p1',
      title: 'Oferta da semana',
      description: '',
      offerPrice: price,
      startsAt: start,
      endsAt: end ?? start.add(const Duration(days: 7)),
    );

    test('preço da oferta precisa ser menor que o normal', () {
      expect(validateOfferForm(form(), _product), isNull);
      expect(validateOfferForm(form(price: '50,00'), _product), isNotNull);
      expect(validateOfferForm(form(price: '60'), _product), isNotNull);
    });

    test('exige produto e datas em ordem', () {
      expect(validateOfferForm(form(), null), isNotNull);
      expect(validateOfferForm(form(end: start), _product), isNotNull);
    });
  });

  group('validateStoreForm', () {
    StoreForm form({
      String name = 'Barraca da Maria',
      List<String> cats = const ['hortifruti'],
      bool delivery = true,
      bool pickup = true,
      String whatsapp = '',
      String fee = '5,00',
      String document = '529.982.247-25',
    }) => StoreForm(
      name: name,
      segment: 'Hortifruti',
      document: document,
      description: '',
      whatsapp: whatsapp,
      street: 'Centro de Abastecimento',
      number: '12',
      neighborhood: 'Centro',
      categoryIds: cats,
      offersDelivery: delivery,
      offersPickup: pickup,
      deliveryFee: fee,
      minOrder: '',
    );

    test('aceita loja completa e converte valores', () {
      expect(validateStoreForm(form()), isNull);
      final store = storeFromForm(form(whatsapp: '(75) 99999-0000'));
      expect(store.deliveryFeeCents, 500);
      expect(store.whatsapp, '75999990000');
      expect(store.address?.neighborhood, 'Centro');
    });

    test('recusa loja sem categoria, sem entrega nem retirada', () {
      expect(validateStoreForm(form(cats: const [])), isNotNull);
      expect(
        validateStoreForm(form(delivery: false, pickup: false)),
        isNotNull,
      );
      expect(validateStoreForm(form(whatsapp: '123')), isNotNull);
    });

    test('exige CPF ou CNPJ válido e descobre o tipo sozinho', () {
      expect(validateStoreForm(form(document: '')), isNotNull);
      expect(validateStoreForm(form(document: '111.111.111-11')), isNotNull);
      expect(validateStoreForm(form(document: '529.982.247')), isNotNull);
      expect(validateStoreForm(form(document: '529.982.247-25')), isNull);
      expect(validateStoreForm(form(document: '11.222.333/0001-81')), isNull);
      expect(validateStoreForm(form(document: '11.222.333/0001-80')), isNotNull);
      // CNPJ alfanumérico (exemplo da Receita Federal).
      expect(validateStoreForm(form(document: '12.abc.345/01de-35')), isNull);

      expect(form().legal.document, '52998224725');
      expect(form().legal.documentType, StoreDocumentType.cpf);
      final cnpj = form(document: '12.ABC.345/01DE-35').legal;
      expect(cnpj.documentType, StoreDocumentType.cnpj);
      expect(cnpj.document, '12ABC34501DE35');
      expect(cnpj.formatted, '12.ABC.345/01DE-35');
    });
  });

  test('buildDashboard soma as vendas de hoje sem os cancelados', () {
    final now = DateTime(2026, 11, 20, 15);
    final data = buildDashboard(
      orders: [
        _order(OrderStatus.pending, createdAt: now, price: 1000),
        _order(OrderStatus.preparing, createdAt: now, price: 2000),
        _order(OrderStatus.canceled, createdAt: now, price: 9999),
        _order(
          OrderStatus.delivered,
          createdAt: now.subtract(const Duration(days: 1)),
          price: 5000,
        ),
      ],
      products: [
        _product,
        _product.copyWith(id: 'p2', stock: 0),
        _product.copyWith(id: 'p3', isActive: false),
      ],
      offers: [
        Offer(
          id: 'o1',
          storeId: 's1',
          storeName: 'Loja',
          productId: 'p1',
          productName: 'Camisa',
          title: 'Oferta',
          originalPriceCents: 5000,
          offerPriceCents: 4000,
          categoryId: 'moda',
          startsAt: now.subtract(const Duration(days: 1)),
          endsAt: now.add(const Duration(days: 1)),
        ),
      ],
      now: now,
    );

    expect(data.todayOrders, 2);
    expect(data.todayRevenueCents, 3000);
    expect(data.pendingOrders, 1);
    expect(data.inProgressOrders, 1);
    expect(data.activeProducts, 2);
    expect(data.outOfStockProducts, 1);
    expect(data.activeOffers, 1);
  });
}
