import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/providers.dart';
import '../../../utils/app_exception.dart';

class EmailVerificationState {
  const EmailVerificationState({
    this.isBusy = false,
    this.message,
    this.isError = false,
  });

  final bool isBusy;
  final String? message;
  final bool isError;
}

/// Confirmação de e-mail com os recursos do Firebase Authentication:
/// o Firebase manda o link e o app só confere `emailVerified`.
class EmailVerificationViewModel extends Notifier<EmailVerificationState> {
  @override
  EmailVerificationState build() => const EmailVerificationState();

  Future<void> resend() async {
    state = const EmailVerificationState(isBusy: true);
    try {
      await ref.read(authRepositoryProvider).sendEmailVerification();
      if (!ref.mounted) return;
      final email = ref.read(authStateProvider).value?.email ?? 'seu e-mail';
      state = EmailVerificationState(
        message: 'Enviamos um novo link para $email. Confira também o spam.',
      );
    } on AppException catch (e) {
      if (ref.mounted) {
        state = EmailVerificationState(message: e.message, isError: true);
      }
    }
  }

  /// Confere no Firebase se o link já foi aberto. Devolve `true` se sim.
  Future<bool> check() async {
    state = const EmailVerificationState(isBusy: true);
    try {
      final verified = await ref
          .read(authRepositoryProvider)
          .refreshEmailVerification();
      if (ref.mounted) {
        state = verified
            ? const EmailVerificationState(message: 'E-mail confirmado!')
            : const EmailVerificationState(
                message:
                    'Ainda não confirmado. Abra o link que enviamos e toque '
                    'aqui de novo.',
                isError: true,
              );
      }
      return verified;
    } on AppException catch (e) {
      if (ref.mounted) {
        state = EmailVerificationState(message: e.message, isError: true);
      }
      return false;
    }
  }
}

final emailVerificationViewModelProvider =
    NotifierProvider.autoDispose<
      EmailVerificationViewModel,
      EmailVerificationState
    >(EmailVerificationViewModel.new);
