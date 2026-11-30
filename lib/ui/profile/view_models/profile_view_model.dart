import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
    this.emailVerified = false,
    this.addressCount = 0,
    this.addressSummary,
    this.ordersCount = 0,
    this.neighborhoodsCount = 0,
  });

  /// Visitante (sem login).
  const ProfileData.guest()
    : this(
        name: 'Visitante',
        email: 'Entre para comprar e acompanhar pedidos',
        photoUrl: null,
        isGuest: true,
        ordersInProgress: 0,
      );

  final String name;
  final String email;
  final String? photoUrl;
  final String? phone;
  final bool isGuest;
  final int ordersInProgress;
  final UserRole role;

  /// E-mail confirmado pelo link do Firebase Authentication.
  final bool emailVerified;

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

/// Dados do perfil do usuário logado (ou do visitante).
final profileViewModelProvider = Provider.autoDispose<ProfileData>((ref) {
  final user = ref.watch(currentUserProvider).value;
  if (user == null) return const ProfileData.guest();

  final orders = ref.watch(allOrdersProvider);
  final inProgress = orders.where((o) => o.inProgress).length;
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
    emailVerified: ref.watch(emailVerifiedProvider),
    ordersInProgress: inProgress,
    role: user.role,
    storeId: user.storeId,
    addressCount: addresses.length,
    addressSummary: neighborhoods.isEmpty ? null : neighborhoods.join(', '),
    ordersCount: delivered.length,
    neighborhoodsCount: storeNeighborhoods.length,
  );
});

/// Ações do perfil: sair, senha e importar o seed (admin).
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

  /// Grava no Firestore o seed de `assets/seed/seed_data.json` (só admin).
  Future<String> importDemoData() async {
    // Lê o repositório ANTES de qualquer await: este provider é autoDispose
    // e é descartado logo depois do `ref.read` da tela. Usar `_ref` depois
    // da espera lançava erro e a importação parava sem aviso nenhum.
    final seed = _ref.read(seedRepositoryProvider);
    try {
      final json = await rootBundle.loadString('assets/seed/seed_data.json');
      final count = await seed.importJson(json);
      return '$count documentos gravados no Firestore.';
    } on AppException catch (e) {
      return e.message;
    } on Object catch (e) {
      // Qualquer outra falha aparece na tela, em vez de sumir.
      return 'Não foi possível importar os dados: $e';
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
  const ProfileEditState({
    this.isSaving = false,
    this.errorMessage,
    this.newPhoto,
  });

  final bool isSaving;
  final String? errorMessage;

  /// Foto escolhida na galeria/câmera, enviada ao salvar.
  final Uint8List? newPhoto;
}

class ProfileEditViewModel extends Notifier<ProfileEditState> {
  @override
  ProfileEditState build() => const ProfileEditState();

  void setPhoto(Uint8List bytes) => state = ProfileEditState(newPhoto: bytes);

  /// Devolve `true` se salvou.
  Future<bool> save({required String name, String? phone}) async {
    final photo = state.newPhoto;
    if (name.trim().length < 2) {
      state = ProfileEditState(
        errorMessage: 'Informe seu nome.',
        newPhoto: photo,
      );
      return false;
    }
    final digits = phone?.replaceAll(RegExp(r'\D'), '') ?? '';
    if (digits.isNotEmpty && (digits.length < 10 || digits.length > 11)) {
      state = ProfileEditState(
        errorMessage: 'Telefone deve ter DDD + número (10 ou 11 dígitos).',
        newPhoto: photo,
      );
      return false;
    }
    final uid = ref.read(authStateProvider).value?.uid;
    if (uid == null) return false;

    state = ProfileEditState(isSaving: true, newPhoto: photo);
    final keepAlive = ref.keepAlive();
    try {
      final photoUrl = photo == null
          ? null
          : await ref
                .read(mediaRepositoryProvider)
                .upload(ownerId: uid, bytes: photo);
      await ref
          .read(userRepositoryProvider)
          .updateProfile(uid, name: name, phone: phone, photoUrl: photoUrl);
      if (ref.mounted) state = const ProfileEditState();
      return true;
    } on AppException catch (e) {
      if (ref.mounted) {
        state = ProfileEditState(errorMessage: e.message, newPhoto: photo);
      }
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
