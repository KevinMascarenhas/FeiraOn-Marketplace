/// Faixa com imagem e textos (banner da Home, capa de Categorias).
class BannerContent {
  const BannerContent({
    this.badge,
    this.title,
    this.subtitle,
    this.imageUrl,
  });

  final String? badge;
  final String? title;

  /// `null` = o app calcula um texto a partir dos dados (ex.: nº de lojas).
  final String? subtitle;
  final String? imageUrl;

  factory BannerContent.fromMap(Object? value) {
    if (value is! Map) return const BannerContent();
    return BannerContent(
      badge: value['badge'] as String?,
      title: value['title'] as String?,
      subtitle: value['subtitle'] as String?,
      imageUrl: value['imageUrl'] as String?,
    );
  }

  Map<String, dynamic> toMap() => {
    'badge': badge,
    'title': title,
    'subtitle': subtitle,
    'imageUrl': imageUrl,
  };
}

/// Conteúdo editável do app — documento `app_config/home`, mantido pela
/// administração no console (antes ficava fixo no código).
class HomeConfig {
  const HomeConfig({
    this.heroBanner = const BannerContent(),
    this.categoriesCover = const BannerContent(),
    this.supportWhatsapp,
  });

  final BannerContent heroBanner;
  final BannerContent categoriesCover;

  /// WhatsApp do suporte do FeiraOn (só dígitos, com DDD).
  final String? supportWhatsapp;

  factory HomeConfig.fromMap(Map<String, dynamic> map) => HomeConfig(
    heroBanner: BannerContent.fromMap(map['heroBanner']),
    categoriesCover: BannerContent.fromMap(map['categoriesCover']),
    supportWhatsapp: map['supportWhatsapp'] as String?,
  );

  Map<String, dynamic> toMap() => {
    'heroBanner': heroBanner.toMap(),
    'categoriesCover': categoriesCover.toMap(),
    'supportWhatsapp': supportWhatsapp,
  };
}
