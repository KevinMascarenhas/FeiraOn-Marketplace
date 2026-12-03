import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/providers.dart';
import '../../../domain/models/address.dart';
import '../../../domain/models/app_notification.dart';
import '../../../domain/models/offer.dart';
import '../../../domain/models/order.dart';
import '../../../domain/models/product.dart';
import '../../../domain/models/store.dart';
import '../../../domain/models/store_legal.dart';
import '../../../utils/app_exception.dart';
import '../../../utils/documents.dart';
import '../../../utils/formatters.dart';

// =====================================================================
// Loja do lojista logado
// =====================================================================

/// Id da loja do usuário logado (`null` = não é lojista).
final sellerStoreIdProvider = Provider.autoDispose<String?>((ref) {
  final user = ref.watch(currentUserProvider).value;
  if (user == null || !user.isSeller) return null;
  return user.storeId;
});

final sellerStoreProvider = StreamProvider.autoDispose<Store?>((ref) {
  final storeId = ref.watch(sellerStoreIdProvider);
  if (storeId == null) return Stream.value(null);
  return ref.watch(storeRepositoryProvider).watchById(storeId);
});

/// Documento da loja (CNPJ/CPF), para o formulário. `null` = não tem.
final sellerStoreLegalProvider = StreamProvider.autoDispose<StoreLegal?>((
  ref,
) {
  final storeId = ref.watch(sellerStoreIdProvider);
  if (storeId == null) return Stream.value(null);
  return ref.watch(storeRepositoryProvider).watchLegal(storeId);
});

final sellerProductsProvider = StreamProvider.autoDispose<List<Product>>((ref) {
  final storeId = ref.watch(sellerStoreIdProvider);
  if (storeId == null) return Stream.value(const []);
  return ref.watch(productRepositoryProvider).watchAllOfStore(storeId);
});

final sellerOrdersProvider = StreamProvider.autoDispose<List<Order>>((ref) {
  final storeId = ref.watch(sellerStoreIdProvider);
  if (storeId == null) return Stream.value(const []);
  return ref.watch(orderRepositoryProvider).watchStoreOrders(storeId);
});

final sellerOffersProvider = StreamProvider.autoDispose<List<Offer>>((ref) {
  final storeId = ref.watch(sellerStoreIdProvider);
  if (storeId == null) return Stream.value(const []);
  return ref.watch(offerRepositoryProvider).watchByStore(storeId);
});

// =====================================================================
// Painel (resumo)
// =====================================================================

class SellerDashboard {
  const SellerDashboard({
    required this.pendingOrders,
    required this.inProgressOrders,
    required this.todayRevenueCents,
    required this.todayOrders,
    required this.activeProducts,
    required this.outOfStockProducts,
    required this.activeOffers,
  });

  final int pendingOrders;
  final int inProgressOrders;

  /// Soma dos pedidos de hoje que não foram cancelados.
  final int todayRevenueCents;
  final int todayOrders;
  final int activeProducts;
  final int outOfStockProducts;
  final int activeOffers;
}

SellerDashboard buildDashboard({
  required List<Order> orders,
  required List<Product> products,
  required List<Offer> offers,
  DateTime? now,
}) {
  final at = now ?? DateTime.now();
  bool isToday(DateTime? d) =>
      d != null && d.year == at.year && d.month == at.month && d.day == at.day;
  final today = [
    for (final o in orders)
      if (isToday(o.createdAt) && o.status != OrderStatus.canceled) o,
  ];
  return SellerDashboard(
    pendingOrders: orders.where((o) => o.status == OrderStatus.pending).length,
    inProgressOrders: orders
        .where((o) => !o.status.isFinished && o.status != OrderStatus.pending)
        .length,
    todayRevenueCents: today.fold(0, (sum, o) => sum + o.totalCents),
    todayOrders: today.length,
    activeProducts: products.where((p) => p.isActive).length,
    outOfStockProducts: products.where((p) => p.isActive && !p.inStock).length,
    activeOffers: offers.where((o) => o.isValidAt(at)).length,
  );
}

final sellerDashboardProvider = Provider.autoDispose<SellerDashboard>((ref) {
  return buildDashboard(
    orders: ref.watch(sellerOrdersProvider).value ?? const [],
    products: ref.watch(sellerProductsProvider).value ?? const [],
    offers: ref.watch(sellerOffersProvider).value ?? const [],
  );
});

// =====================================================================
// Cadastro e edição da loja
// =====================================================================

/// Dados digitados no formulário da loja.
class StoreForm {
  const StoreForm({
    required this.name,
    required this.segment,
    required this.description,
    required this.whatsapp,
    required this.street,
    required this.number,
    required this.neighborhood,
    required this.categoryIds,
    required this.offersDelivery,
    required this.offersPickup,
    required this.deliveryFee,
    required this.minOrder,
    required this.document,
    this.isOpen = true,
    this.hubId,
    this.latitude,
    this.longitude,
  });

  final String name;
  final String segment;
  final String description;
  final String whatsapp;
  final String street;
  final String number;
  final String neighborhood;
  final List<String> categoryIds;
  final bool offersDelivery;
  final bool offersPickup;

  /// Texto dos campos de valor ("5,00").
  final String deliveryFee;
  final String minOrder;
  final bool isOpen;

  /// CPF ou CNPJ da loja, como foi digitado (obrigatório; fica na área
  /// privada). O tipo é descoberto pelo conteúdo, ver [StoreLegal.fromInput].
  final String document;

  StoreDocumentType get documentType => StoreDocumentType.detect(document);

  /// Polo comercial escolhido (`null` = nenhum).
  final String? hubId;

  /// Localização da loja pelo GPS (opcional; sem ela a loja não aparece em
  /// "Lojas próximas").
  final double? latitude;
  final double? longitude;

  StoreLegal get legal => StoreLegal.fromInput(document);
}

/// Valida o formulário e devolve a mensagem do primeiro erro.
String? validateStoreForm(StoreForm form) {
  if (form.name.trim().length < 3) return 'Informe o nome da loja.';
  if (form.categoryIds.isEmpty || form.segment.trim().isEmpty) {
    return 'Escolha o que a loja vende (pelo menos uma opção).';
  }
  if (normalizeDocument(form.document).isEmpty) {
    return 'Informe o CPF ou o CNPJ da loja.';
  }
  if (!isDocumentComplete(form.document)) {
    return 'Documento incompleto: o CPF tem 11 números e o CNPJ, 14 '
        'caracteres.';
  }
  if (!form.legal.isValid) {
    return '${form.documentType.label} inválido. Confira os números.';
  }
  if (!form.offersDelivery && !form.offersPickup) {
    return 'A loja precisa fazer entrega, retirada ou as duas.';
  }
  if (form.street.trim().isEmpty || form.neighborhood.trim().isEmpty) {
    return 'Informe rua e bairro da loja.';
  }
  final digits = form.whatsapp.replaceAll(RegExp(r'\D'), '');
  if (digits.isNotEmpty && (digits.length < 10 || digits.length > 11)) {
    return 'WhatsApp deve ter DDD + número.';
  }
  if (form.deliveryFee.trim().isNotEmpty &&
      parseCents(form.deliveryFee) == null) {
    return 'Taxa de entrega inválida.';
  }
  if (form.minOrder.trim().isNotEmpty && parseCents(form.minOrder) == null) {
    return 'Pedido mínimo inválido.';
  }
  return null;
}

/// Converte o formulário na loja (mantendo os campos de [base]).
Store storeFromForm(StoreForm form, {Store? base, String ownerId = ''}) {
  final digits = form.whatsapp.replaceAll(RegExp(r'\D'), '');
  final address = Address(
    label: 'Loja',
    street: form.street.trim(),
    number: form.number.trim().isEmpty ? 's/n' : form.number.trim(),
    neighborhood: form.neighborhood.trim(),
  );
  final store =
      base ?? Store(id: '', ownerId: ownerId, name: form.name.trim());
  return store.copyWith(
    name: form.name.trim(),
    description: form.description.trim(),
    whatsapp: digits.isEmpty ? null : digits,
    address: address,
    categoryIds: form.categoryIds,
    offersDelivery: form.offersDelivery,
    offersPickup: form.offersPickup,
    deliveryFeeCents: form.offersDelivery
        ? (parseCents(form.deliveryFee) ?? 0)
        : 0,
    minOrderCents: parseCents(form.minOrder) ?? 0,
    isOpen: form.isOpen,
    hubId: form.hubId,
    latitude: form.latitude,
    longitude: form.longitude,
  );
}

class SaveState {
  const SaveState({this.isSaving = false, this.errorMessage});

  final bool isSaving;
  final String? errorMessage;
}

/// Cadastro da loja ("Quero vender no FeiraOn") e edição no painel.
class StoreFormViewModel extends Notifier<SaveState> {
  @override
  SaveState build() => const SaveState();

  /// Devolve `true` se salvou.
  Future<bool> save(StoreForm form, {Store? existing}) async {
    final error = validateStoreForm(form);
    if (error != null) {
      state = SaveState(errorMessage: error);
      return false;
    }
    final uid = ref.read(authStateProvider).value?.uid;
    if (uid == null) {
      state = const SaveState(errorMessage: 'Entre na sua conta.');
      return false;
    }
    state = const SaveState(isSaving: true);
    final keepAlive = ref.keepAlive();
    try {
      final repository = ref.read(storeRepositoryProvider);
      final store = storeFromForm(form, base: existing, ownerId: uid);
      if (existing == null) {
        // As regras do Firestore leem "e-mail confirmado" do token de
        // login, que pode estar desatualizado (ex.: confirmou o e-mail e
        // reabriu o app). Atualiza antes de criar a loja.
        final verified = await ref
            .read(authRepositoryProvider)
            .refreshEmailVerification();
        if (!verified) {
          if (ref.mounted) {
            state = const SaveState(
              errorMessage:
                  'Confirme seu e-mail pelo link que enviamos antes de '
                  'cadastrar a loja.',
            );
          }
          return false;
        }
        await repository.createForOwner(
          uid: uid,
          store: store,
          segment: form.segment.trim(),
          legal: form.legal,
        );
      } else {
        await repository.update(
          store,
          segment: form.segment.trim(),
          legal: form.legal,
        );
      }
      if (ref.mounted) state = const SaveState();
      return true;
    } on AppException catch (e) {
      if (ref.mounted) state = SaveState(errorMessage: e.message);
      return false;
    } finally {
      keepAlive.close();
    }
  }

  Future<String?> setOpen(String storeId, bool isOpen) async {
    try {
      await ref.read(storeRepositoryProvider).setOpen(storeId, isOpen);
      return null;
    } on AppException catch (e) {
      return e.message;
    }
  }
}

final storeFormViewModelProvider =
    NotifierProvider.autoDispose<StoreFormViewModel, SaveState>(
      StoreFormViewModel.new,
    );

// =====================================================================
// Produtos
// =====================================================================

/// Dados digitados no formulário de produto.
class ProductForm {
  const ProductForm({
    required this.name,
    required this.description,
    required this.price,
    required this.stock,
    required this.categoryId,
    required this.unit,
    required this.isActive,
    this.sizes = '',
    this.imageUrls = const [],
    this.newImages = const [],
  });

  final String name;
  final String description;

  /// Texto do campo de preço ("12,50").
  final String price;
  final String stock;
  final String? categoryId;
  final ProductUnit unit;
  final bool isActive;

  /// Tamanhos separados por vírgula ("P, M, G" ou "38, 39, 40").
  final String sizes;

  /// Fotos já salvas (`media:<id>` ou links da internet). A primeira é a
  /// capa.
  final List<String> imageUrls;

  /// Fotos novas da galeria/câmera, enviadas ao salvar (`MediaRepository`).
  final List<Uint8List> newImages;
}

/// Foto válida: enviada pelo app (`media:<id>`) ou link http(s).
bool isValidImageUrl(String url) {
  if (url.startsWith('media:')) return url.length > 'media:'.length;
  final uri = Uri.tryParse(url.trim());
  return uri != null &&
      (uri.scheme == 'https' || uri.scheme == 'http') &&
      uri.host.isNotEmpty;
}

String? validateProductForm(ProductForm form) {
  if (form.name.trim().length < 3) return 'Informe o nome do produto.';
  final price = parseCents(form.price);
  if (price == null || price <= 0) return 'Informe um preço válido.';
  if (form.categoryId == null) return 'Escolha a categoria.';
  final stock = int.tryParse(form.stock.trim());
  if (stock == null || stock < 0) return 'Informe o estoque (0 ou mais).';
  if (form.imageUrls.isEmpty && form.newImages.isEmpty) {
    return 'Adicione pelo menos uma foto do produto.';
  }
  if (!form.imageUrls.every(isValidImageUrl)) {
    return 'Algum link de foto é inválido (precisa começar com https://).';
  }
  return null;
}

/// Tamanhos digitados -> lista sem repetição ("P, M,,G" -> [P, M, G]).
List<String> parseSizes(String text) => {
  for (final s in text.split(RegExp(r'[,;]')))
    if (s.trim().isNotEmpty) s.trim(),
}.toList();

class ProductFormViewModel extends Notifier<SaveState> {
  @override
  SaveState build() => const SaveState();

  /// Cria ou atualiza o produto. Devolve `true` se salvou.
  Future<bool> save(ProductForm form, {Product? existing}) async {
    final error = validateProductForm(form);
    if (error != null) {
      state = SaveState(errorMessage: error);
      return false;
    }
    final store = ref.read(sellerStoreProvider).value;
    if (store == null) {
      state = const SaveState(errorMessage: 'Loja não encontrada.');
      return false;
    }
    state = const SaveState(isSaving: true);
    final keepAlive = ref.keepAlive();
    try {
      final repository = ref.read(productRepositoryProvider);
      final id = existing?.id ?? repository.newId();
      final media = ref.read(mediaRepositoryProvider);
      final uploaded = [
        for (final bytes in form.newImages)
          await media.upload(ownerId: store.ownerId, bytes: bytes),
      ];
      final product = Product(
        id: id,
        storeId: store.id,
        storeName: store.name,
        categoryId: form.categoryId!,
        name: form.name.trim(),
        description: form.description.trim(),
        priceCents: parseCents(form.price)!,
        imageUrls: [
          for (final url in form.imageUrls) url.trim(),
          ...uploaded,
        ],
        unit: form.unit,
        stock: int.parse(form.stock.trim()),
        isActive: form.isActive,
      );
      final extras = {'sizes': parseSizes(form.sizes)};
      if (existing == null) {
        await repository.create(product, extras: extras);
      } else {
        await repository.update(product, extras: extras);
      }
      if (ref.mounted) state = const SaveState();
      return true;
    } on AppException catch (e) {
      if (ref.mounted) state = SaveState(errorMessage: e.message);
      return false;
    } finally {
      keepAlive.close();
    }
  }

  Future<String?> setActive(Product product, bool isActive) async {
    try {
      await ref
          .read(productRepositoryProvider)
          .setActive(product.id, isActive);
      return null;
    } on AppException catch (e) {
      return e.message;
    }
  }

  Future<String?> delete(Product product) async {
    try {
      await ref.read(productRepositoryProvider).delete(product.id);
      return null;
    } on AppException catch (e) {
      return e.message;
    }
  }
}

final productFormViewModelProvider =
    NotifierProvider.autoDispose<ProductFormViewModel, SaveState>(
      ProductFormViewModel.new,
    );

// =====================================================================
// Pedidos da loja
// =====================================================================

/// Próximos status que a LOJA pode dar (ciclo da seção 3.8 do doc de
/// entidades). "Entregue" é o cliente quem confirma, em "Meus pedidos".
List<OrderStatus> nextStatuses(Order order) => switch (order.status) {
  OrderStatus.pending => [OrderStatus.confirmed, OrderStatus.canceled],
  OrderStatus.confirmed => [OrderStatus.preparing, OrderStatus.canceled],
  OrderStatus.preparing => [
    order.deliveryType == DeliveryType.pickup
        ? OrderStatus.readyForPickup
        : OrderStatus.outForDelivery,
  ],
  OrderStatus.outForDelivery ||
  OrderStatus.readyForPickup ||
  OrderStatus.delivered ||
  OrderStatus.canceled => const [],
};

/// Texto do botão que leva o pedido para [status].
String actionLabelFor(OrderStatus status) => switch (status) {
  OrderStatus.confirmed => 'Aceitar pedido',
  OrderStatus.preparing => 'Começar a preparar',
  OrderStatus.outForDelivery => 'Saiu para entrega',
  OrderStatus.readyForPickup => 'Pronto para retirada',
  OrderStatus.delivered => 'Marcar como entregue',
  OrderStatus.canceled => 'Recusar / cancelar',
  OrderStatus.pending => 'Voltar para pendente',
};

/// Filtro da tela de pedidos da loja.
enum SellerOrdersTab {
  open('Em aberto'),
  finished('Finalizados');

  const SellerOrdersTab(this.label);
  final String label;
}

class SellerOrdersViewModel extends Notifier<SellerOrdersTab> {
  @override
  SellerOrdersTab build() => SellerOrdersTab.open;

  void selectTab(SellerOrdersTab tab) => state = tab;

  Future<String?> advance(Order order, OrderStatus status) async {
    if (!nextStatuses(order).contains(status)) {
      return 'Mudança de status inválida.';
    }
    try {
      await ref.read(orderRepositoryProvider).updateStatus(order.id, status);
      // Avisa o cliente da mudança (o status já está salvo).
      await ref
          .read(notificationRepositoryProvider)
          .send(order.customerId, AppNotification.statusChanged(order, status));
      return null;
    } on AppException catch (e) {
      return e.message;
    }
  }
}

final sellerOrdersViewModelProvider =
    NotifierProvider.autoDispose<SellerOrdersViewModel, SellerOrdersTab>(
      SellerOrdersViewModel.new,
    );

final visibleSellerOrdersProvider = Provider.autoDispose<List<Order>>((ref) {
  final tab = ref.watch(sellerOrdersViewModelProvider);
  final orders = ref.watch(sellerOrdersProvider).value ?? const [];
  return [
    for (final o in orders)
      if ((tab == SellerOrdersTab.open) != o.status.isFinished) o,
  ];
});

// =====================================================================
// Ofertas
// =====================================================================

class OfferForm {
  const OfferForm({
    required this.productId,
    required this.title,
    required this.description,
    required this.offerPrice,
    required this.startsAt,
    required this.endsAt,
    this.isActive = true,
  });

  final String? productId;
  final String title;
  final String description;
  final String offerPrice;
  final DateTime startsAt;
  final DateTime endsAt;
  final bool isActive;
}

String? validateOfferForm(OfferForm form, Product? product) {
  if (product == null) return 'Escolha o produto da oferta.';
  if (form.title.trim().isEmpty) {
    return 'Dê um título à oferta (ex.: "Oferta da semana").';
  }
  final price = parseCents(form.offerPrice);
  if (price == null || price <= 0) return 'Informe o preço da oferta.';
  if (price >= product.priceCents) {
    return 'O preço da oferta precisa ser menor que '
        '${formatPrice(product.priceCents)}.';
  }
  if (!form.endsAt.isAfter(form.startsAt)) {
    return 'A data final precisa ser depois da inicial.';
  }
  return null;
}

class OfferFormViewModel extends Notifier<SaveState> {
  @override
  SaveState build() => const SaveState();

  Future<bool> save(OfferForm form, {Offer? existing}) async {
    final products = ref.read(sellerProductsProvider).value ?? const [];
    Product? product;
    for (final p in products) {
      if (p.id == form.productId) product = p;
    }
    final error = validateOfferForm(form, product);
    if (error != null) {
      state = SaveState(errorMessage: error);
      return false;
    }
    final store = ref.read(sellerStoreProvider).value;
    if (store == null || product == null) return false;

    state = const SaveState(isSaving: true);
    final keepAlive = ref.keepAlive();
    try {
      final offer = Offer(
        id: existing?.id ?? '',
        storeId: store.id,
        storeName: store.name,
        productId: product.id,
        productName: product.name,
        imageUrl: product.mainImage,
        title: form.title.trim(),
        description: form.description.trim(),
        originalPriceCents: product.priceCents,
        offerPriceCents: parseCents(form.offerPrice)!,
        categoryId: product.categoryId,
        startsAt: form.startsAt,
        endsAt: form.endsAt,
        isActive: form.isActive,
      );
      final repository = ref.read(offerRepositoryProvider);
      if (existing == null) {
        await repository.create(offer);
      } else {
        await repository.update(offer);
      }
      if (ref.mounted) state = const SaveState();
      return true;
    } on AppException catch (e) {
      if (ref.mounted) state = SaveState(errorMessage: e.message);
      return false;
    } finally {
      keepAlive.close();
    }
  }

  Future<String?> setActive(Offer offer, bool isActive) async {
    try {
      await ref.read(offerRepositoryProvider).setActive(offer.id, isActive);
      return null;
    } on AppException catch (e) {
      return e.message;
    }
  }

  Future<String?> delete(Offer offer) async {
    try {
      await ref.read(offerRepositoryProvider).delete(offer.id);
      return null;
    } on AppException catch (e) {
      return e.message;
    }
  }
}

final offerFormViewModelProvider =
    NotifierProvider.autoDispose<OfferFormViewModel, SaveState>(
      OfferFormViewModel.new,
    );
