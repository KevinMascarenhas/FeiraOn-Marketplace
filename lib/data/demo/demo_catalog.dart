import '../../domain/models/address.dart';
import '../../domain/models/listings.dart';
import '../../domain/models/order.dart';
import '../../domain/models/product.dart';
import '../../domain/models/store.dart';
import 'demo_images.dart';

/// Dados de demonstração copiados dos protótipos do Stitch.
///
/// Servem para o app já abrir com as telas preenchidas enquanto o
/// Firestore está vazio. Quando o catálogo real existir, troque o
/// `CatalogRepository` para ler do Firestore — as telas não mudam.
abstract final class DemoCatalog {
  // ---------------------------------------------------------------------
  // Lojas
  // ---------------------------------------------------------------------
  static const _centro = Address(
    street: 'Rua Marechal Deodoro',
    number: '142',
    neighborhood: 'Centro',
  );

  static const stores = <StoreListing>[
    StoreListing(
      store: Store(
        id: 'esporte-cia',
        ownerId: 'demo',
        name: 'Esporte & Cia',
        description: 'Artigos esportivos, calçados e vestuário',
        logoUrl: DemoImages.logoEsporteCia,
        bannerUrl: DemoImages.esporteCiaBanner,
        address: _centro,
        categoryIds: ['moda', 'esportes'],
        ratingAverage: 4.8,
        ratingCount: 124,
      ),
      initials: 'EC',
      segment: 'Artigos esportivos e calçados',
      neighborhood: 'Centro',
      distanceKm: 1.2,
      rating: 4.8,
      reviewCount: 124,
      openLabel: 'Aberto até às 19h',
      closesAt: '19:00',
      tag: 'Entrega Hoje',
      logoBadge: 'OFICIAL',
      productCount: 18,
      favoritePerk: 'Mais de 120 produtos cadastrados',
      icon: 'sports_soccer',
      coverUrl: DemoImages.esporteCiaCover,
      landmark: 'Próximo à Praça da Bandeira',
      about:
          'Há mais de 8 anos vestindo os atletas e entusiastas de Feira de '
          'Santana. Trabalhamos exclusivamente com produtos originais das '
          'melhores marcas nacionais e internacionais, com garantia e '
          'atendimento personalizado.',
    ),
    StoreListing(
      store: Store(
        id: 'king-modas',
        ownerId: 'demo',
        name: 'King Modas',
        description: 'Vestuário masculino e feminino',
        logoUrl: DemoImages.logoKingModas,
        bannerUrl: DemoImages.kingModasCover,
        address: Address(
          street: 'Av. Getúlio Vargas',
          number: '880',
          neighborhood: 'Getúlio Vargas',
        ),
        categoryIds: ['moda'],
        ratingAverage: 4.9,
        ratingCount: 88,
      ),
      initials: 'KM',
      segment: 'Vestuário masculino e feminino',
      neighborhood: 'Getúlio Vargas',
      distanceKm: 0.8,
      rating: 4.9,
      reviewCount: 88,
      openLabel: 'Aberto até às 18h30',
      closesAt: '18:30',
      tag: 'Retirada Grátis',
      tagHighlighted: true,
      productCount: 64,
      favoritePerk: 'Cupom de 10% no 1º pedido',
      icon: 'checkroom',
      coverUrl: DemoImages.kingModasCover,
      about:
          'Moda masculina e feminina com peças para o dia a dia e ocasiões '
          'especiais, direto do coração comercial de Feira de Santana.',
    ),
    StoreListing(
      store: Store(
        id: 'tech-cell',
        ownerId: 'demo',
        name: 'Tech Cell Acessórios',
        description: 'Smartphones, cabos e assistência rápida',
        logoUrl: DemoImages.logoTechCell,
        address: Address(
          street: 'Rua Kalilândia',
          number: '35',
          neighborhood: 'Kalilândia',
        ),
        categoryIds: ['eletronicos'],
        ratingAverage: 4.6,
        ratingCount: 205,
      ),
      initials: 'TC',
      segment: 'Smartphones, cabos e assistência rápida',
      neighborhood: 'Kalilândia',
      distanceKm: 2.1,
      rating: 4.6,
      reviewCount: 205,
      openLabel: 'Aberto até às 18h',
      closesAt: '18:00',
      tag: 'Entrega Expressa',
      productCount: 42,
      icon: 'phonelink_ring',
      about:
          'Acessórios para celular, fones e assistência técnica rápida com '
          'garantia.',
    ),
    StoreListing(
      store: Store(
        id: 'pe-no-chao',
        ownerId: 'demo',
        name: 'Pé no Chão Calçados',
        description: 'Calçados Femininos',
        logoUrl: DemoImages.logoPeNoChao,
        address: _centro,
        categoryIds: ['moda'],
        ratingAverage: 4.7,
        ratingCount: 95,
      ),
      initials: 'PC',
      segment: 'Calçados Femininos',
      neighborhood: 'Centro • Praça da Bandeira',
      distanceKm: 1.5,
      rating: 4.7,
      reviewCount: 95,
      tag: 'Frete Grátis',
      productCount: 37,
      icon: 'footprint',
      about:
          'Sandálias, rasteiras e calçados femininos para todas as ocasiões.',
    ),
    StoreListing(
      store: Store(
        id: 'feiraguai-imports',
        ownerId: 'demo',
        name: 'Feiraguai Imports Box 42',
        description: 'Eletrônicos & Smartwatches',
        logoUrl: DemoImages.boxFeiraguaiImports,
        categoryIds: ['eletronicos', 'moda'],
        ratingAverage: 4.8,
        ratingCount: 160,
      ),
      initials: 'FI',
      segment: 'Acessórios & Variedades',
      neighborhood: 'Feiraguai',
      distanceKm: 1.4,
      rating: 4.8,
      reviewCount: 160,
      tag: 'Pix & Cartão',
      logoBadge: 'BOX 42',
      productCount: 80,
      icon: 'devices',
      hubId: 'feiraguai',
      boxLocation: 'Box 42 - Corredor B',
      boxNote: '⚡ Retirada Balcão em 15 min',
      about:
          'Eletrônicos, smartwatches e variedades com pronta entrega no box.',
    ),
    StoreListing(
      store: Store(
        id: 'alfa-eletronicos',
        ownerId: 'demo',
        name: 'Alfa Eletrônicos & Games',
        description: 'Acessórios de Celular & Controles',
        logoUrl: DemoImages.boxAlfa,
        categoryIds: ['eletronicos'],
        ratingAverage: 4.7,
        ratingCount: 92,
      ),
      initials: 'AE',
      segment: 'Acessórios de Celular & Controles',
      neighborhood: 'Feiraguai',
      distanceKm: 1.4,
      rating: 4.7,
      reviewCount: 92,
      productCount: 55,
      icon: 'sports_esports',
      hubId: 'feiraguai',
      boxLocation: 'Box 115 - Corredor D',
      boxNote: '🔧 Troca de tela e película',
      about:
          'Games, controles e acessórios de celular com assistência técnica.',
    ),
    StoreListing(
      store: Store(
        id: 'bahia-tenis',
        ownerId: 'demo',
        name: 'Bahia Tênis Multimarcas',
        description: 'Calçados & Streetwear',
        logoUrl: DemoImages.boxBahiaTenis,
        categoryIds: ['moda'],
        ratingAverage: 4.9,
        ratingCount: 110,
      ),
      initials: 'BT',
      segment: 'Calçados & Streetwear',
      neighborhood: 'Feiraguai',
      distanceKm: 1.4,
      rating: 4.9,
      reviewCount: 110,
      productCount: 70,
      icon: 'footprint',
      hubId: 'feiraguai',
      boxLocation: 'Box 78 - Corredor C',
      boxNote: '👟 Grade completa 34 ao 43',
      about: 'Tênis e streetwear multimarcas com grade completa.',
    ),
  ];

  /// Ordem do protótipo: "Lojas próximas" (Home) e "Lojas em destaque".
  static const nearbyStoreIds = ['esporte-cia', 'king-modas', 'tech-cell'];
  static const featuredStoreIds = [
    'esporte-cia',
    'king-modas',
    'tech-cell',
    'pe-no-chao',
    'feiraguai-imports',
  ];

  // ---------------------------------------------------------------------
  // Produtos
  // ---------------------------------------------------------------------
  static const products = <ProductListing>[
    ProductListing(
      product: Product(
        id: 'air-force-1',
        storeId: 'esporte-cia',
        storeName: 'Esporte & Cia',
        categoryId: 'moda',
        name: 'Tênis Nike Air Force 1',
        description:
            'Tênis Nike Air Force 1, clássico e confortável, ideal para o dia '
            'a dia. Disponível em várias cores e numerações em nossa loja '
            'física no centro de Feira de Santana.',
        priceCents: 24990,
        imageUrls: [
          DemoImages.airForceMain,
          DemoImages.airForceThumb1,
          DemoImages.airForceThumb2,
          DemoImages.airForceThumb3,
          DemoImages.airForceThumb4,
        ],
        stock: 4,
      ),
      thumbUrl: DemoImages.airForceSearch,
      oldPriceCents: 29990,
      rating: 4.8,
      reviewCount: 124,
      categoryLabel: 'Calçados Masculinos e Unissex',
      shortInfo: 'Tamanhos: 38 ao 43',
      cardBadge: 'Novo',
      searchNote: ListingNote(
        icon: 'bolt',
        label: 'Pronto em 45 min',
        trailing: 'Retirada no Centro',
        tone: NoteTone.primary,
      ),
      favoriteNote: ListingNote(
        icon: 'store',
        label: 'Disponível para retirada',
        tone: NoteTone.primary,
      ),
      sizes: ['38', '39', '40', '41', '42', '43'],
      defaultSize: '40',
      specs: [
        ProductSpec(icon: 'layers', label: 'Cabedal', value: 'Couro Legítimo'),
        ProductSpec(
          icon: 'air',
          label: 'Amortecimento',
          value: 'Tecnologia Air',
        ),
      ],
    ),
    ProductListing(
      product: Product(
        id: 'runfalcon-3',
        storeId: 'esporte-cia',
        storeName: 'Esporte & Cia',
        categoryId: 'moda',
        name: 'Tênis Adidas Runfalcon 3.0',
        description:
            'Tênis de corrida leve, com entressola macia para treinos e '
            'caminhadas.',
        priceCents: 19990,
        imageUrls: [DemoImages.storeRunfalcon],
        stock: 6,
      ),
      thumbUrl: DemoImages.runfalcon,
      rating: 4.6,
      reviewCount: 98,
      categoryLabel: 'Calçados Esportivos',
      shortInfo: 'Corrida e caminhada',
      searchNote: ListingNote(
        icon: 'moped',
        label: 'Entrega Hoje',
        trailing: 'Frete R\$ 7,90',
        tone: NoteTone.secondary,
      ),
      sizes: ['38', '39', '40', '41', '42', '43'],
      defaultSize: '41',
    ),
    ProductListing(
      product: Product(
        id: 'casual-street',
        storeId: 'king-modas',
        storeName: 'King Modas',
        categoryId: 'moda',
        name: 'Tênis Casual Street Bicolor',
        description: 'Tênis casual bicolor, confortável para o dia a dia.',
        priceCents: 9990,
        imageUrls: [DemoImages.streetSneaker],
        stock: 8,
      ),
      thumbUrl: DemoImages.casualBicolor,
      oldPriceCents: 13990,
      rating: 4.8,
      reviewCount: 85,
      categoryLabel: 'Calçados Casuais',
      shortInfo: 'Tamanhos: 37 ao 44',
      searchNote: ListingNote(
        icon: 'local_shipping',
        label: 'Frete Grátis acima de R\$ 90',
        trailing: 'Pertinho de você',
        tone: NoteTone.highlight,
      ),
      sizes: ['37', '38', '39', '40', '41', '42'],
      defaultSize: '40',
    ),
    ProductListing(
      product: Product(
        id: 'old-skool',
        storeId: 'feiraguai-imports',
        storeName: 'Feiraguai Imports',
        categoryId: 'moda',
        name: 'Tênis Vans Old Skool Canvas',
        description: 'O clássico de lona com a faixa lateral, pronta entrega.',
        priceCents: 17990,
        imageUrls: [DemoImages.oldSkoolCasual],
        stock: 3,
      ),
      thumbUrl: DemoImages.oldSkool,
      oldPriceCents: 22900,
      rating: 4.7,
      reviewCount: 102,
      categoryLabel: 'Calçados Casuais',
      cardBadge: 'Oferta Box',
      searchNote: ListingNote(
        icon: 'storefront',
        label: 'Pronta Entrega no Box',
        trailing: 'Verificar Numerações',
      ),
      boxNote: ListingNote(
        icon: 'inventory_2',
        label: 'Últimos pares',
        tone: NoteTone.secondary,
      ),
      sizes: ['38', '39', '40', '41', '42', '43'],
      defaultSize: '39',
    ),
    ProductListing(
      product: Product(
        id: 'fone-pro-tws',
        storeId: 'tech-cell',
        storeName: 'Tech Cell Eletrônicos',
        categoryId: 'eletronicos',
        name: 'Fone Bluetooth Pro TWS',
        description:
            'Fone sem fio com estojo de carregamento, cancelamento de ruído e '
            'até 24 horas de bateria.',
        priceCents: 5990,
        imageUrls: [DemoImages.earbudsTws],
        stock: 12,
      ),
      thumbUrl: DemoImages.bluetoothEarbuds,
      oldPriceCents: 7990,
      rating: 4.7,
      reviewCount: 64,
      categoryLabel: 'Áudio',
      shortInfo: 'Cor Preto fosco',
      boxNote: ListingNote(
        icon: 'bolt',
        label: 'Pronta Entrega no Box',
        tone: NoteTone.primary,
      ),
    ),
    ProductListing(
      product: Product(
        id: 'sandalia-trancada',
        storeId: 'pe-no-chao',
        storeName: 'Loja Pé no Chão',
        categoryId: 'moda',
        name: 'Sandália Trançada',
        description: 'Sandália trançada artesanal, leve e confortável.',
        priceCents: 4790,
        imageUrls: [DemoImages.braidedSandal],
        stock: 10,
      ),
      thumbUrl: DemoImages.braidedSandal,
      oldPriceCents: 5990,
      rating: 4.9,
      reviewCount: 51,
      categoryLabel: 'Calçados Femininos',
      sizes: ['34', '35', '36', '37', '38', '39'],
      defaultSize: '36',
    ),
    ProductListing(
      product: Product(
        id: 'rasteira-feminina',
        storeId: 'pe-no-chao',
        storeName: 'Pé no Chão Calçados',
        categoryId: 'moda',
        name: 'Sandália Rasteira Feminina',
        description: 'Rasteira feminina com tiras finas e palmilha macia.',
        priceCents: 5900,
        imageUrls: [DemoImages.flatSandal],
        stock: 7,
      ),
      thumbUrl: DemoImages.flatSandal,
      rating: 4.6,
      reviewCount: 33,
      categoryLabel: 'Calçados Femininos',
      favoriteNote: ListingNote(
        icon: 'local_shipping',
        label: 'Entrega em até 2h',
      ),
      sizes: ['34', '35', '36', '37', '38', '39'],
      defaultSize: '36',
    ),
    ProductListing(
      product: Product(
        id: 'camiseta-basica',
        storeId: 'king-modas',
        storeName: 'King Modas',
        categoryId: 'moda',
        name: 'Camiseta Básica Algodão',
        description: 'Camiseta 100% algodão, disponível em várias cores.',
        priceCents: 4990,
        imageUrls: [DemoImages.basicTshirt],
        stock: 20,
      ),
      thumbUrl: DemoImages.basicTshirt,
      rating: 4.8,
      reviewCount: 40,
      categoryLabel: 'Moda Masculina',
      shortInfo: 'Cores variadas • Tamanhos P ao GG',
      sizes: ['P', 'M', 'G', 'GG'],
      defaultSize: 'M',
    ),
    ProductListing(
      product: Product(
        id: 'camisa-dry-fit',
        storeId: 'esporte-cia',
        storeName: 'Esporte & Cia',
        categoryId: 'esportes',
        name: 'Camisa Dri-FIT Esporte',
        description: 'Camisa esportiva com tecido térmico respirável.',
        priceCents: 6990,
        imageUrls: [DemoImages.dryFitShirt],
        stock: 15,
      ),
      thumbUrl: DemoImages.dryFitShirt,
      rating: 4.7,
      reviewCount: 22,
      categoryLabel: 'Vestuário Esportivo',
      shortInfo: 'Tecido térmico respirável',
      sizes: ['P', 'M', 'G', 'GG'],
      defaultSize: 'M',
    ),
    ProductListing(
      product: Product(
        id: 'meia-pack-3',
        storeId: 'esporte-cia',
        storeName: 'Esporte & Cia',
        categoryId: 'esportes',
        name: 'Meia Cano Médio Pack 3',
        description: 'Kit com 3 pares de meia de algodão com elastano.',
        priceCents: 2990,
        imageUrls: [DemoImages.socksPack],
        stock: 30,
      ),
      thumbUrl: DemoImages.socksPack,
      rating: 4.5,
      reviewCount: 18,
      categoryLabel: 'Acessórios Esportivos',
      shortInfo: 'Algodão com elastano',
    ),
    ProductListing(
      product: Product(
        id: 'smartwatch-ultra',
        storeId: 'alfa-eletronicos',
        storeName: 'Alfa Eletrônicos & Games',
        categoryId: 'eletronicos',
        name: 'Smartwatch Ultra 49mm',
        description:
            'Smartwatch com tela grande, monitor cardíaco e notificações do '
            'celular.',
        priceCents: 12900,
        imageUrls: [DemoImages.smartwatchUltra],
        stock: 5,
      ),
      thumbUrl: DemoImages.smartwatchUltra,
      oldPriceCents: 16000,
      rating: 4.6,
      reviewCount: 47,
      categoryLabel: 'Smartwatches',
      cardBadge: 'Top 1',
      boxNote: ListingNote(
        icon: 'verified',
        label: 'Garantia FeiraOn',
        tone: NoteTone.primary,
      ),
    ),
  ];

  /// "Ofertas perto de você" (Home).
  static const nearbyOfferIds = [
    'casual-street',
    'fone-pro-tws',
    'sandalia-trancada',
  ];

  /// Vitrine da página da loja Esporte & Cia (ordem do protótipo).
  static const storeShowcaseIds = {
    'esporte-cia': [
      'air-force-1',
      'runfalcon-3',
      'camisa-dry-fit',
      'meia-pack-3',
    ],
  };

  // ---------------------------------------------------------------------
  // Polos comerciais
  // ---------------------------------------------------------------------
  static const hubs = <CommercialHub>[
    CommercialHub(
      id: 'feiraguai',
      name: 'Polo Comercial Feiraguai',
      shortName: 'Feiraguai',
      area: 'Praça da Bandeira • Centro',
      address:
          'Praça Presidente Médici (Praça da Bandeira) - Centro, Feira de '
          'Santana - BA',
      coverUrl: DemoImages.poloFeiraguai,
      storeCount: 120,
      segment: 'Box, Moda & Eletrônicos',
      segmentIcon: 'storefront',
      description:
          'O maior polo comercial a céu aberto do interior da Bahia, reunindo '
          'centenas de boxes especializados em eletrônicos, vestuário, '
          'calçados e variedades com pronta entrega e preços imbatíveis.',
      rating: 4.8,
      badge: 'Mais visitado',
      openLabel: 'Circuito Ativo Hoje até 18h',
      historyLabel: '+40 Anos de História',
      departments: [
        HubDepartment(label: 'Eletrônicos & Games', icon: 'devices'),
        HubDepartment(label: 'Moda & Acessórios', icon: 'apparel'),
        HubDepartment(label: 'Calçados', icon: 'footprint'),
        HubDepartment(label: 'Assistência Técnica', icon: 'build'),
      ],
      offerProductIds: ['fone-pro-tws', 'old-skool', 'smartwatch-ultra'],
      storeIds: ['feiraguai-imports', 'alfa-eletronicos', 'bahia-tenis'],
    ),
    CommercialHub(
      id: 'boulevard',
      name: 'Boulevard Shopping Feira',
      shortName: 'Boulevard Shopping Feira',
      area: 'Av. João Durval • Caseb',
      address: 'Av. João Durval Carneiro - Caseb, Feira de Santana - BA',
      coverUrl: DemoImages.poloBoulevard,
      storeCount: 85,
      segment: 'Grandes marcas e lazer',
      segmentIcon: 'shopping_bag',
      description:
          'Shopping com grandes marcas, praça de alimentação e lazer para '
          'toda a família.',
      rating: 4.7,
    ),
    CommercialHub(
      id: 'fraga-maia',
      name: 'Polo Fraga Maia',
      shortName: 'Polo Fraga Maia',
      area: 'Av. Fraga Maia • Mangabeira',
      address: 'Av. Fraga Maia - Mangabeira, Feira de Santana - BA',
      coverUrl: DemoImages.poloFragaMaia,
      storeCount: 42,
      segment: 'Gastronomia & Pubs',
      segmentIcon: 'restaurant',
      description: 'Restaurantes, bares e pubs ao longo da Av. Fraga Maia.',
      rating: 4.6,
    ),
    CommercialHub(
      id: 'marechal',
      name: 'Comércio da Marechal',
      shortName: 'Comércio da Marechal',
      area: 'Rua Marechal Deodoro • Centro',
      address: 'Rua Marechal Deodoro - Centro, Feira de Santana - BA',
      coverUrl: DemoImages.poloMarechal,
      storeCount: 64,
      segment: 'Varejo tradicional',
      segmentIcon: 'store',
      description:
          'O varejo tradicional do Centro: lojas de rua com tudo o que a '
          'cidade precisa.',
      rating: 4.7,
    ),
  ];

  // ---------------------------------------------------------------------
  // Categorias
  // ---------------------------------------------------------------------
  static const categories = <CategorySummary>[
    CategorySummary(
      id: 'moda',
      name: 'Moda',
      icon: 'checkroom',
      storeCount: 84,
      isPopular: true,
      hasDeals: true,
    ),
    CategorySummary(
      id: 'eletronicos',
      name: 'Eletrônicos',
      icon: 'devices',
      storeCount: 52,
      tone: NoteTone.highlight,
      isPopular: true,
      fastDelivery: true,
      hasDeals: true,
    ),
    CategorySummary(
      id: 'casa',
      name: 'Casa',
      icon: 'home',
      storeCount: 46,
      tone: NoteTone.neutral,
    ),
    CategorySummary(
      id: 'beleza',
      name: 'Beleza',
      icon: 'spa',
      storeCount: 38,
      fastDelivery: true,
    ),
    CategorySummary(
      id: 'alimentacao',
      name: 'Alimentação',
      icon: 'restaurant',
      storeCount: 95,
      tone: NoteTone.highlight,
      isPopular: true,
      fastDelivery: true,
    ),
    CategorySummary(
      id: 'esportes',
      name: 'Esportes',
      icon: 'fitness_center',
      storeCount: 27,
      tone: NoteTone.neutral,
      hasDeals: true,
    ),
    CategorySummary(
      id: 'ferramentas',
      name: 'Ferramentas',
      icon: 'home_repair_service',
      storeCount: 31,
      tone: NoteTone.neutral,
    ),
    CategorySummary(
      id: 'veiculos',
      name: 'Veículos',
      icon: 'directions_car',
      storeCount: 22,
    ),
    CategorySummary(
      id: 'servicos',
      name: 'Serviços',
      icon: 'build',
      storeCount: 39,
      tone: NoteTone.highlight,
      fastDelivery: true,
    ),
  ];

  // ---------------------------------------------------------------------
  // Pedidos e favoritos do usuário de demonstração
  // ---------------------------------------------------------------------
  static const orders = <OrderListing>[
    OrderListing(
      number: '#001234',
      storeId: 'esporte-cia',
      storeName: 'Esporte & Cia',
      storeIcon: 'sports_soccer',
      storeLocation: 'Centro • Feira de Santana',
      status: OrderStatus.outForDelivery,
      productId: 'air-force-1',
      productName: 'Tênis Nike Air Force 1',
      itemDetail: 'Tamanho 40 • 1 unidade',
      imageUrl: DemoImages.orderAirForce,
      totalCents: 24990,
      paymentLabel: 'Pix aprovado',
      paymentConfirmed: true,
      dateLabel: 'Hoje às 14:32',
      statusNote: 'Entrega motoboy até 16:30',
    ),
    OrderListing(
      number: '#001198',
      storeId: 'tech-cell',
      storeName: 'Tech Cell Box 12',
      storeIcon: 'phonelink_ring',
      storeLocation: 'Feiraguai • FSA',
      status: OrderStatus.delivered,
      productId: 'fone-pro-tws',
      productName: 'Fone Bluetooth Pro TWS',
      itemDetail: 'Cor Preto fosco • 1 unidade',
      imageUrl: DemoImages.orderEarbuds,
      totalCents: 5990,
      paymentLabel: 'Pago via Cartão',
      dateLabel: 'Ontem às 18:15',
      statusNote: 'Recebido com sucesso',
    ),
  ];

  static const favoriteProductIds = {
    'air-force-1',
    'fone-pro-tws',
    'camiseta-basica',
    'rasteira-feminina',
  };
  static const favoriteStoreIds = {'esporte-cia', 'king-modas'};

  /// Perfil exibido enquanto ninguém fez login.
  static const profileName = 'João Nicolas';
  static const profileEmail = 'joao@email.com';
  static const profilePhoto = DemoImages.avatar;
}
