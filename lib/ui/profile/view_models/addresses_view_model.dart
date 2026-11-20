import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/providers.dart';
import '../../../domain/models/address.dart';
import '../../../utils/app_exception.dart';

/// Endereços salvos do usuário logado (vazio para visitantes).
final addressesProvider = StreamProvider.autoDispose<List<Address>>((ref) {
  final uid = ref.watch(authStateProvider.select((s) => s.value?.uid));
  if (uid == null) return Stream.value(const []);
  return ref.watch(addressRepositoryProvider).watch(uid);
});

/// Valida o formulário de endereço. Devolve a mensagem do primeiro erro.
String? validateAddress(Address address) {
  if (address.street.trim().isEmpty) return 'Informe a rua.';
  if (address.number.trim().isEmpty) return 'Informe o número (ou "s/n").';
  if (address.neighborhood.trim().isEmpty) return 'Informe o bairro.';
  final zip = address.zipCode?.replaceAll(RegExp(r'\D'), '') ?? '';
  if (zip.isNotEmpty && zip.length != 8) return 'CEP deve ter 8 dígitos.';
  return null;
}

class AddressFormState {
  const AddressFormState({this.isSaving = false, this.errorMessage});

  final bool isSaving;
  final String? errorMessage;
}

/// Salvar e excluir endereços (tela "Meus endereços").
class AddressFormViewModel extends Notifier<AddressFormState> {
  @override
  AddressFormState build() => const AddressFormState();

  /// Devolve `true` se salvou.
  Future<bool> save(Address address) async {
    final error = validateAddress(address);
    if (error != null) {
      state = AddressFormState(errorMessage: error);
      return false;
    }
    final uid = ref.read(authStateProvider).value?.uid;
    if (uid == null) {
      state = const AddressFormState(
        errorMessage: 'Entre na sua conta para salvar endereços.',
      );
      return false;
    }
    state = const AddressFormState(isSaving: true);
    final keepAlive = ref.keepAlive();
    try {
      await ref.read(addressRepositoryProvider).save(uid, address);
      if (ref.mounted) state = const AddressFormState();
      return true;
    } on AppException catch (e) {
      if (ref.mounted) state = AddressFormState(errorMessage: e.message);
      return false;
    } finally {
      keepAlive.close();
    }
  }

  Future<String?> delete(String addressId) async {
    final uid = ref.read(authStateProvider).value?.uid;
    if (uid == null) return 'Entre na sua conta.';
    try {
      await ref.read(addressRepositoryProvider).delete(uid, addressId);
      return null;
    } on AppException catch (e) {
      return e.message;
    }
  }
}

final addressFormViewModelProvider =
    NotifierProvider.autoDispose<AddressFormViewModel, AddressFormState>(
      AddressFormViewModel.new,
    );
