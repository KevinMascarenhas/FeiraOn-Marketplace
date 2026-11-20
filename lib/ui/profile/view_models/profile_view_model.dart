import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/demo/demo_catalog.dart';
import '../../../data/providers.dart';
import '../../../domain/models/app_user.dart';
import '../../../domain/models/order.dart';
import '../../../utils/app_exception.dart';
import '../../orders/view_models/orders_view_model.dart';
import 'addresses_view_model.dart';

class ProfileData {
  const ProfileData({
    required this.name,
    required this.email,
    required this.photoUrl,
    required this.isGuest,
    required this.ordersInProgress,
    this.role = UserRole.customer,
    this.storeId,
    this.phone,
    this.addressCount = 0,
    this.addressSummary,
    this.ordersCount = 0,
    this.neighborhoodsCount = 0,
  });

  final String name;
  final String email;
  final String? photoUrl;
  final String? phone;

  /// Visitante (sem login): mostra o perfil de demonstração do protótipo.
  final bool isGuest;
  final int ordersInProgress;
  final UserRole role;

  /// Loja do lojista (`null` para clientes).
  final String? storeId;
  final int addressCount;

  /// Bairros dos endereços salvos (ex.: "Centro, SIM").
  final String? addressSummary;

  /// Pedidos entregues (estatística "Compras").
  final int ordersCount;

  /// Bairros diferentes das lojas onde comprou (estatística "Bairros").
  final int neighborhoodsCount;

  bool get isSeller => role == UserRole.seller && storeId != null;
  bool get isAdmin => role == UserRole.admin;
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

  final addresses = ref.watch(addressesProvider).value ?? const [];
  final neighborhoods = {for (final a in addresses) a.neighborhood};
  final rawOrders = ref.watch(customerOrdersProvider).value ?? const [];
  final delivered = [
    for (final o in rawOrders)
      if (o.status == OrderStatus.delivered) o,
  ];
  final catalog = ref.watch(catalogRepositoryProvider);
  final storeNeighborhoods = {
    for (final o in delivered) ?catalog.storeById(o.storeId)?.neighborhood,
  };

  return ProfileData(
    name: user.name,
    email: user.email,
    phone: user.phone,
    photoUrl: user.photoUrl,
    isGuest: false,
    ordersInProgress: inProgress,
    role: user.role,
    storeId: user.storeId,
    addressCount: addresses.length,
    addressSummary: neighborhoods.isEmpty ? null : neighborhoods.join(', '),
    ordersCount: delivered.length,
    neighborhoodsCount: storeNeighborhoods.length,
  );
});

/// Ações do perfil: sair, editar dados e popular o banco (admin).
class ProfileActions {
  const ProfileActions(this._ref);

  final Ref _ref;

  Future<void> signOut() => _ref.read(authRepositoryProvider).signOut();

  /// Envia o e-mail de troca de senha. Devolve a mensagem para o usuário.
  Future<String> sendPasswordReset(String email) async {
    try {
      await _ref.read(authRepositoryProvider).sendPasswordReset(email);
      return 'Enviamos um link para $email.';
    } on AppException catch (e) {
      return e.message;
    }
  }

  /// Grava os dados do protótipo no Firestore. Devolve a mensagem final.
  Future<String> seedDemoData() async {
    try {
      final count = await _ref.read(seedRepositoryProvider).seedDemoCatalog();
      return '$count documentos gravados no Firestore.';
    } on AppException catch (e) {
      return e.message;
    }
  }
}

final profileActionsProvider = Provider.autoDispose<ProfileActions>(
  ProfileActions.new,
);

// ---------------------------------------------------------------------
// Editar perfil
// ---------------------------------------------------------------------

class ProfileEditState {
  const ProfileEditState({this.isSaving = false, this.errorMessage});

  final bool isSaving;
  final String? errorMessage;
}

class ProfileEditViewModel extends Notifier<ProfileEditState> {
  @override
  ProfileEditState build() => const ProfileEditState();

  /// Devolve `true` se salvou. [photoUrl] é o link de uma imagem pública
  /// (o projeto está no plano gratuito do Firebase, sem Storage).
  Future<bool> save({
    required String name,
    String? phone,
    String? photoUrl,
  }) async {
    if (name.trim().length < 2) {
      state = const ProfileEditState(errorMessage: 'Informe seu nome.');
      return false;
    }
    final digits = phone?.replaceAll(RegExp(r'\D'), '') ?? '';
    if (digits.isNotEmpty && (digits.length < 10 || digits.length > 11)) {
      state = const ProfileEditState(
        errorMessage: 'Telefone deve ter DDD + número (10 ou 11 dígitos).',
      );
      return false;
    }
    final photo = photoUrl?.trim() ?? '';
    final uri = Uri.tryParse(photo);
    if (photo.isNotEmpty &&
        (uri == null || !uri.scheme.startsWith('http') || uri.host.isEmpty)) {
      state = const ProfileEditState(
        errorMessage: 'O link da foto precisa começar com https://',
      );
      return false;
    }
    final uid = ref.read(authStateProvider).value?.uid;
    if (uid == null) return false;

    state = const ProfileEditState(isSaving: true);
    final keepAlive = ref.keepAlive();
    try {
      await ref
          .read(userRepositoryProvider)
          .updateProfile(
            uid,
            name: name,
            phone: phone,
            photoUrl: photo.isEmpty ? null : photo,
          );
      if (ref.mounted) state = const ProfileEditState();
      return true;
    } on AppException catch (e) {
      if (ref.mounted) state = ProfileEditState(errorMessage: e.message);
      return false;
    } finally {
      keepAlive.close();
    }
  }
}

final profileEditViewModelProvider =
    NotifierProvider.autoDispose<ProfileEditViewModel, ProfileEditState>(
      ProfileEditViewModel.new,
    );
