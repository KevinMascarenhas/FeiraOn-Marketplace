import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/providers.dart';
import '../../../domain/models/coordinates.dart';
import '../../../utils/app_exception.dart';

class UserLocationState {
  const UserLocationState({this.position, this.isLoading = false, this.error});

  /// Última posição do usuário (`null` = ainda não temos).
  final Coordinates? position;
  final bool isLoading;
  final String? error;
}

/// Localização do usuário (estado global).
///
/// Ao abrir o app, lê a posição em silêncio se a permissão já foi dada; o
/// pedido de permissão só aparece quando o usuário toca em "Usar minha
/// localização". A posição vai para `userPositionProvider`, que calcula a
/// distância das lojas no catálogo.
class UserLocationViewModel extends Notifier<UserLocationState> {
  @override
  UserLocationState build() {
    unawaited(Future(() => _load(ask: false)));
    return const UserLocationState();
  }

  /// Pede a localização (com o pop-up de permissão, se preciso) e devolve a
  /// posição, ou `null` com a mensagem em `state.error`.
  Future<Coordinates?> request() => _load(ask: true);

  Future<Coordinates?> _load({required bool ask}) async {
    if (state.isLoading) return state.position;
    state = UserLocationState(position: state.position, isLoading: true);
    final service = ref.read(locationServiceProvider);
    try {
      final position = await service.current(ask: ask);
      if (!ref.mounted) return position;
      if (position != null) {
        ref.read(userPositionProvider.notifier).set(position);
      }
      state = UserLocationState(position: position ?? state.position);
      return position;
    } on AppException catch (e) {
      if (ref.mounted) {
        state = UserLocationState(position: state.position, error: e.message);
      }
      return null;
    }
  }
}

final userLocationViewModelProvider =
    NotifierProvider<UserLocationViewModel, UserLocationState>(
      UserLocationViewModel.new,
    );
