import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/providers.dart';
import '../../../domain/models/listings.dart';

class HubDetail {
  const HubDetail({
    required this.hub,
    required this.offers,
    required this.stores,
  });

  final CommercialHub hub;
  final List<ProductListing> offers;
  final List<StoreListing> stores;
}

/// Dados do polo comercial (rota `/polo/:id`). `null` = não encontrado.
final hubDetailProvider = Provider.autoDispose.family<HubDetail?, String>((
  ref,
  hubId,
) {
  final catalog = ref.watch(catalogRepositoryProvider);
  final hub = catalog.hubById(hubId);
  if (hub == null) return null;
  return HubDetail(
    hub: hub,
    offers: catalog.productsByIds(hub.offerProductIds),
    stores: catalog.storesByIds(hub.storeIds),
  );
});

/// Departamento selecionado no polo (`null` = "Todas").
class HubDepartmentViewModel extends Notifier<String?> {
  @override
  String? build() => null;

  void select(String? department) => state = department;
}

final hubDepartmentViewModelProvider =
    NotifierProvider.autoDispose<HubDepartmentViewModel, String?>(
      HubDepartmentViewModel.new,
    );
