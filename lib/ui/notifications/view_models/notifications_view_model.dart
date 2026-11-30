import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/providers.dart';
import '../../../domain/models/app_notification.dart';
import '../../../utils/app_exception.dart';

/// Avisos do usuário logado (vazio para visitantes).
///
/// Estado global (sem autoDispose): o sino da barra superior mostra os não
/// lidos em qualquer tela.
final notificationsProvider = StreamProvider<List<AppNotification>>((ref) {
  final uid = ref.watch(authStateProvider.select((s) => s.value?.uid));
  if (uid == null) return Stream.value(const []);
  return ref.watch(notificationRepositoryProvider).watch(uid);
});

/// Quantidade de avisos ainda não lidos (selo do sino).
final unreadNotificationsProvider = Provider<int>((ref) {
  final notifications =
      ref.watch(notificationsProvider).value ?? const <AppNotification>[];
  return notifications.where((n) => !n.read).length;
});

class NotificationsViewModel extends Notifier<void> {
  @override
  void build() {}

  /// Marca um aviso como lido (ao tocar nele).
  /// Devolve a mensagem de erro, ou `null` se deu certo.
  Future<String?> markRead(AppNotification notification) =>
      notification.read ? Future<String?>.value() : _mark([notification.id]);

  /// "Marcar todas como lidas".
  Future<String?> markAllRead() {
    final notifications =
        ref.read(notificationsProvider).value ?? const <AppNotification>[];
    return _mark([
      for (final n in notifications)
        if (!n.read) n.id,
    ]);
  }

  Future<String?> _mark(List<String> ids) async {
    final uid = ref.read(authStateProvider).value?.uid;
    if (uid == null || ids.isEmpty) return null;
    final repository = ref.read(notificationRepositoryProvider);
    try {
      await repository.markRead(uid, ids);
      return null;
    } on AppException catch (e) {
      return e.message;
    }
  }
}

final notificationsViewModelProvider =
    NotifierProvider.autoDispose<NotificationsViewModel, void>(
      NotificationsViewModel.new,
    );
