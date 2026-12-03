import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/providers.dart';
import '../../../domain/models/app_notification.dart';
import '../../../domain/models/price_alert.dart';
import '../../../utils/app_exception.dart';

/// Alertas de preço do usuário logado, por id do produto (vazio para
/// visitantes: o alerta exige conta, porque fica salvo no Firestore).
final priceAlertsProvider = StreamProvider<Map<String, PriceAlert>>((ref) {
  final uid = ref.watch(authStateProvider.select((s) => s.value?.uid));
  if (uid == null) return Stream.value(const {});
  return ref.watch(favoritesRepositoryProvider).watchPriceAlerts(uid);
});

/// Alerta de um produto (`null` = sem alerta).
final priceAlertProvider = Provider.family<PriceAlert?, String>(
  (ref, productId) => ref.watch(
    priceAlertsProvider.select((alerts) => alerts.value?[productId]),
  ),
);

/// Cria, muda e remove alertas (folha "Avise-me quando o preço cair").
class PriceAlertsViewModel extends Notifier<void> {
  @override
  void build() {}

  /// Salva o alerta e devolve a mensagem de erro, ou `null` se deu certo.
  Future<String?> save(String productId, int targetPriceCents) async {
    final uid = ref.read(authStateProvider).value?.uid;
    if (uid == null) return 'Entre na sua conta para criar alertas de preço.';
    if (targetPriceCents <= 0) return 'Informe um preço maior que zero.';
    try {
      await ref
          .read(favoritesRepositoryProvider)
          .setPriceAlert(uid, productId, targetPriceCents);
      return null;
    } on AppException catch (e) {
      return e.message;
    }
  }

  Future<String?> remove(String productId) async {
    final uid = ref.read(authStateProvider).value?.uid;
    if (uid == null) return null;
    try {
      await ref.read(favoritesRepositoryProvider).removePriceAlert(uid, productId);
      return null;
    } on AppException catch (e) {
      return e.message;
    }
  }
}

final priceAlertsViewModelProvider =
    NotifierProvider<PriceAlertsViewModel, void>(PriceAlertsViewModel.new);

/// Vigia dos alertas de preço (sem servidor).
///
/// O Firebase está no plano Spark, sem Cloud Functions, então quem confere
/// os alertas é o próprio app do cliente: o catálogo já chega em tempo
/// real do Firestore, e a cada mudança dele (ou dos alertas) o vigia compara
/// o preço atual de cada favorito com o alvo. Quando chega ao alvo, grava o
/// aviso no sino (`users/{uid}/notifications`).
///
/// Por isso o aviso aparece quando o cliente está com o app aberto ou na
/// próxima vez que abrir — não há push com o app fechado.
///
/// Fica ligado o tempo todo: o `FeiraOnApp` observa este provider.
class PriceAlertWatcher extends Notifier<void> {
  /// Checagens em andamento ("produto:preço"), para não disparar duas
  /// vezes enquanto a primeira ainda está gravando.
  final _inFlight = <String>{};

  @override
  void build() {
    ref.listen(priceAlertsProvider, (_, _) => _check());
    ref.listen(catalogSnapshotProvider, (_, _) => _check());
  }

  void _check() {
    final uid = ref.read(authStateProvider).value?.uid;
    final alerts = ref.read(priceAlertsProvider).value;
    final catalog = ref.read(catalogSnapshotProvider).value;
    if (uid == null || alerts == null || alerts.isEmpty || catalog == null) {
      return;
    }
    final repository = ref.read(favoritesRepositoryProvider);
    for (final alert in alerts.values) {
      final listing = catalog.productById(alert.productId);
      if (listing == null) continue;
      final price = listing.priceCents;
      final key = '${alert.productId}:$price';
      if (_inFlight.contains(key)) continue;

      switch (alert.decide(price)) {
        case PriceAlertAction.none:
          break;
        case PriceAlertAction.reset:
          _inFlight.add(key);
          unawaited(
            repository
                .resetPriceAlert(uid, alert.productId)
                .whenComplete(() => _inFlight.remove(key)),
          );
        case PriceAlertAction.notify:
          _inFlight.add(key);
          unawaited(
            repository
                .notifyPriceAlert(
                  uid,
                  productId: alert.productId,
                  priceCents: price,
                  notification: AppNotification.priceDrop(
                    productId: alert.productId,
                    productName: listing.name,
                    storeName: listing.product.storeName,
                    priceCents: price,
                    targetPriceCents: alert.targetPriceCents,
                  ),
                )
                .whenComplete(() => _inFlight.remove(key)),
          );
      }
    }
  }
}

final priceAlertWatcherProvider = NotifierProvider<PriceAlertWatcher, void>(
  PriceAlertWatcher.new,
);
