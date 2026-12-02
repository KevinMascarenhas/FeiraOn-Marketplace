/// O que fazer com um alerta de preço diante do preço atual do produto.
enum PriceAlertAction {
  /// Nada mudou para o alerta.
  none,

  /// O preço chegou ao alvo (ou caiu mais desde o último aviso): avisar.
  notify,

  /// O preço voltou para cima do alvo: liberar o alerta para avisar de
  /// novo na próxima queda.
  reset,
}

/// Alerta de preço de um produto favoritado.
///
/// Fica no próprio favorito (`users/{uid}/favorites/product_{id}`), nos
/// campos `targetPriceCents` (quanto o cliente quer pagar) e
/// `alertedPriceCents` (preço do último aviso, para não repetir).
/// Desfavoritar o produto apaga o alerta junto.
class PriceAlert {
  const PriceAlert({
    required this.productId,
    required this.targetPriceCents,
    this.alertedPriceCents,
  });

  final String productId;

  /// Avisar quando o preço for menor ou igual a este valor (centavos).
  final int targetPriceCents;

  /// Preço em que o último aviso foi enviado (`null` = ainda não avisou).
  final int? alertedPriceCents;

  @override
  bool operator ==(Object other) =>
      other is PriceAlert &&
      other.productId == productId &&
      other.targetPriceCents == targetPriceCents &&
      other.alertedPriceCents == alertedPriceCents;

  @override
  int get hashCode =>
      Object.hash(productId, targetPriceCents, alertedPriceCents);

  /// Regra do alerta:
  /// - avisa quando o preço fica **menor ou igual** ao alvo;
  /// - não repete o aviso para o mesmo preço, só se cair ainda mais;
  /// - se o preço voltar para cima do alvo, o alerta é liberado e avisa de
  ///   novo na próxima vez que chegar ao alvo.
  PriceAlertAction decide(int currentPriceCents) {
    if (currentPriceCents <= 0) return PriceAlertAction.none;
    final alerted = alertedPriceCents;
    if (currentPriceCents > targetPriceCents) {
      return alerted == null ? PriceAlertAction.none : PriceAlertAction.reset;
    }
    if (alerted == null || currentPriceCents < alerted) {
      return PriceAlertAction.notify;
    }
    return PriceAlertAction.none;
  }

  /// Lê o alerta de um documento de favorito; `null` se não for produto ou
  /// não tiver alerta.
  static PriceAlert? fromFavorite(Map<String, dynamic> map) {
    if (map['kind'] != 'product') return null;
    final target = (map['targetPriceCents'] as num?)?.toInt();
    final productId = map['refId'] as String? ?? '';
    if (target == null || target <= 0 || productId.isEmpty) return null;
    return PriceAlert(
      productId: productId,
      targetPriceCents: target,
      alertedPriceCents: (map['alertedPriceCents'] as num?)?.toInt(),
    );
  }

  /// Sugestões de alvo na folha do alerta: 5%, 10% e 20% abaixo do preço
  /// atual, arredondadas para baixo em reais inteiros quando passa de
  /// R$ 10 (fica mais natural: "R$ 89,00" em vez de "R$ 89,91").
  static List<int> suggestions(int currentPriceCents) => [
    for (final percent in const [5, 10, 20])
      _round(currentPriceCents * (100 - percent) ~/ 100),
  ].where((c) => c > 0 && c < currentPriceCents).toSet().toList();

  static int _round(int cents) => cents >= 1000 ? cents - cents % 100 : cents;
}
