/// O que está sendo avaliado.
enum ReviewTarget {
  product('produto'),
  store('loja');

  const ReviewTarget(this.slug);

  /// Usado na rota `/avaliacoes/:tipo/:id` (ex.: "produto").
  final String slug;

  static ReviewTarget? fromSlug(String? value) {
    for (final target in values) {
      if (target.slug == value) return target;
    }
    return null;
  }
}

/// Produto ou loja avaliado (chave das listas e dos ViewModels).
typedef ReviewSubject = ({ReviewTarget target, String id});

/// Avaliação de uma loja (`stores/{storeId}/reviews/{orderId}`) ou de um
/// produto (`products/{productId}/reviews/{orderId}`).
///
/// O id é o do pedido avaliado: cada pedido entregue vale uma avaliação
/// da loja e uma de cada produto dele. Por isso toda avaliação é de quem
/// comprou de verdade (as regras do Firestore conferem o pedido).
class Review {
  const Review({
    required this.orderId,
    required this.customerId,
    required this.customerName,
    required this.rating,
    this.comment = '',
    this.createdAt,
  });

  final String orderId;
  final String customerId;
  final String customerName;

  /// 1 a 5 estrelas.
  final int rating;
  final String comment;
  final DateTime? createdAt;

  bool get hasComment => comment.trim().isNotEmpty;

  /// Iniciais do autor para o avatar (ex.: "Marcos Silva" -> "MS").
  String get authorInitials {
    final parts = customerName
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  factory Review.fromMap(String id, Map<String, dynamic> map) => Review(
    orderId: id,
    customerId: map['customerId'] as String? ?? '',
    customerName: map['customerName'] as String? ?? 'Cliente',
    rating: ((map['rating'] as num?)?.toInt() ?? 0).clamp(0, 5),
    comment: map['comment'] as String? ?? '',
    createdAt: map['createdAt'] as DateTime?,
  );

  Map<String, dynamic> toMap() => {
    'orderId': orderId,
    'customerId': customerId,
    'customerName': customerName,
    'rating': rating,
    'comment': comment,
    'createdAt': createdAt,
  };
}

/// Resumo das avaliações: média e quantidade por nº de estrelas.
class ReviewSummary {
  const ReviewSummary({required this.average, required this.byStars});

  final double average;

  /// `byStars[5]` = quantas avaliações de 5 estrelas, e assim por diante.
  final Map<int, int> byStars;

  int get count => byStars.values.fold(0, (a, b) => a + b);

  int countFor(int stars) => byStars[stars] ?? 0;

  /// Fração (0 a 1) das avaliações com essa nota, para as barras.
  double shareOf(int stars) => count == 0 ? 0 : countFor(stars) / count;

  factory ReviewSummary.of(List<Review> reviews) {
    final byStars = {for (var s = 1; s <= 5; s++) s: 0};
    var sum = 0;
    for (final r in reviews) {
      if (r.rating < 1) continue;
      byStars[r.rating] = byStars[r.rating]! + 1;
      sum += r.rating;
    }
    final count = byStars.values.fold(0, (a, b) => a + b);
    return ReviewSummary(
      average: count == 0 ? 0 : sum / count,
      byStars: byStars,
    );
  }
}
