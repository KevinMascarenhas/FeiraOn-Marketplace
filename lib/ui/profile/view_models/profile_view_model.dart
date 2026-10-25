import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/demo/demo_catalog.dart';
import '../../../data/providers.dart';
import '../../orders/view_models/orders_view_model.dart';

class ProfileData {
  const ProfileData({
    required this.name,
    required this.email,
    required this.photoUrl,
    required this.isGuest,
    required this.ordersInProgress,
  });

  final String name;
  final String email;
  final String? photoUrl;

  /// Visitante (sem login): mostra o perfil de demonstração do protótipo.
  final bool isGuest;
  final int ordersInProgress;
}

/// Dados do cabeçalho do perfil: usuário logado ou perfil de demonstração.
final profileViewModelProvider = Provider.autoDispose<ProfileData>((ref) {
  final user = ref.watch(currentUserProvider).value;
  final orders = ref.watch(allOrdersProvider);
  final inProgress = orders.where((o) => o.inProgress).length;

  if (user == null) {
    return ProfileData(
      name: DemoCatalog.profileName,
      email: DemoCatalog.profileEmail,
      photoUrl: DemoCatalog.profilePhoto,
      isGuest: true,
      ordersInProgress: inProgress,
    );
  }
  return ProfileData(
    name: user.name,
    email: user.email,
    photoUrl: user.photoUrl ?? DemoCatalog.profilePhoto,
    isGuest: false,
    ordersInProgress: inProgress,
  );
});

/// Sair da conta.
class ProfileActions {
  const ProfileActions(this._ref);

  final Ref _ref;

  Future<void> signOut() => _ref.read(authRepositoryProvider).signOut();
}

final profileActionsProvider = Provider.autoDispose<ProfileActions>(
  ProfileActions.new,
);
