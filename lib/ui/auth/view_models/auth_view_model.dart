import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/providers.dart';
import '../../../utils/app_exception.dart';

/// Abas disponíveis na tela de autenticação (`/login`).
enum AuthTab { signIn, signUp }

/// Estado imutável da tela de login e cadastro.
class AuthState {
  const AuthState({
    this.currentTab = AuthTab.signIn,
    this.isLoading = false,
    this.errorMessage,
    this.infoMessage,
  });

  final AuthTab currentTab;
  final bool isLoading;
  final String? errorMessage;
  final String? infoMessage;

  static const _unset = Object();

  AuthState copyWith({
    AuthTab? currentTab,
    bool? isLoading,
    Object? errorMessage = _unset,
    Object? infoMessage = _unset,
  }) => AuthState(
    currentTab: currentTab ?? this.currentTab,
    isLoading: isLoading ?? this.isLoading,
    errorMessage: identical(errorMessage, _unset)
        ? this.errorMessage
        : errorMessage as String?,
    infoMessage: identical(infoMessage, _unset)
        ? this.infoMessage
        : infoMessage as String?,
  );
}

/// ViewModel da tela `/login` (Entrar, Criar conta e Esqueci minha senha).
class AuthViewModel extends Notifier<AuthState> {
  static final _emailRegex = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  @override
  AuthState build() => const AuthState();

  void setTab(AuthTab tab) {
    if (state.currentTab == tab) return;
    state = state.copyWith(
      currentTab: tab,
      errorMessage: null,
      infoMessage: null,
    );
  }

  void clearMessages() {
    state = state.copyWith(errorMessage: null, infoMessage: null);
  }

  String? _validateEmail(String email) {
    final trimmed = email.trim();
    if (trimmed.isEmpty || !_emailRegex.hasMatch(trimmed)) {
      return 'Informe um e-mail válido.';
    }
    return null;
  }

  String? _validatePassword(String password) {
    if (password.length < 6) {
      return 'A senha deve ter no mínimo 6 caracteres.';
    }
    return null;
  }

  Future<bool> signIn({
    required String email,
    required String password,
  }) async {
    final emailError = _validateEmail(email);
    if (emailError != null) {
      state = state.copyWith(errorMessage: emailError, infoMessage: null);
      return false;
    }

    final passwordError = _validatePassword(password);
    if (passwordError != null) {
      state = state.copyWith(errorMessage: passwordError, infoMessage: null);
      return false;
    }

    state = state.copyWith(
      isLoading: true,
      errorMessage: null,
      infoMessage: null,
    );

    final keepAlive = ref.keepAlive();
    try {
      final repo = ref.read(authRepositoryProvider);
      await repo.signIn(email: email.trim(), password: password);
      if (ref.mounted) {
        state = state.copyWith(isLoading: false);
      }
      return true;
    } on AppException catch (e) {
      if (ref.mounted) {
        state = state.copyWith(isLoading: false, errorMessage: e.message);
      }
      return false;
    } catch (_) {
      if (ref.mounted) {
        state = state.copyWith(
          isLoading: false,
          errorMessage: 'Não foi possível entrar. Tente novamente.',
        );
      }
      return false;
    } finally {
      keepAlive.close();
    }
  }

  Future<bool> signUp({
    required String name,
    required String email,
    String? whatsapp,
    String? phone,
    required String password,
    required String confirmPassword,
  }) async {
    if (name.trim().isEmpty) {
      state = state.copyWith(
        errorMessage: 'O nome é obrigatório.',
        infoMessage: null,
      );
      return false;
    }

    final emailError = _validateEmail(email);
    if (emailError != null) {
      state = state.copyWith(errorMessage: emailError, infoMessage: null);
      return false;
    }

    final passwordError = _validatePassword(password);
    if (passwordError != null) {
      state = state.copyWith(errorMessage: passwordError, infoMessage: null);
      return false;
    }

    if (password != confirmPassword) {
      state = state.copyWith(
        errorMessage: 'As senhas não coincidem.',
        infoMessage: null,
      );
      return false;
    }

    state = state.copyWith(
      isLoading: true,
      errorMessage: null,
      infoMessage: null,
    );

    final keepAlive = ref.keepAlive();
    try {
      final repo = ref.read(authRepositoryProvider);
      final rawPhone = (phone ?? whatsapp)?.trim();
      final cleanPhone =
          (rawPhone != null && rawPhone.isNotEmpty) ? rawPhone : null;

      await repo.signUp(
        name: name.trim(),
        email: email.trim(),
        phone: cleanPhone,
        password: password,
      );
      if (ref.mounted) {
        state = state.copyWith(isLoading: false);
      }
      return true;
    } on AppException catch (e) {
      if (ref.mounted) {
        state = state.copyWith(isLoading: false, errorMessage: e.message);
      }
      return false;
    } catch (_) {
      if (ref.mounted) {
        state = state.copyWith(
          isLoading: false,
          errorMessage: 'Não foi possível criar a conta. Tente novamente.',
        );
      }
      return false;
    } finally {
      keepAlive.close();
    }
  }

  Future<bool> sendPasswordReset({required String email}) async {
    final emailError = _validateEmail(email);
    if (emailError != null) {
      state = state.copyWith(errorMessage: emailError, infoMessage: null);
      return false;
    }

    state = state.copyWith(
      isLoading: true,
      errorMessage: null,
      infoMessage: null,
    );

    final keepAlive = ref.keepAlive();
    try {
      final repo = ref.read(authRepositoryProvider);
      await repo.sendPasswordReset(email.trim());
      if (ref.mounted) {
        state = state.copyWith(
          isLoading: false,
          infoMessage: 'E-mail de redefinição de senha enviado com sucesso.',
        );
      }
      return true;
    } on AppException catch (e) {
      if (ref.mounted) {
        state = state.copyWith(isLoading: false, errorMessage: e.message);
      }
      return false;
    } catch (_) {
      if (ref.mounted) {
        state = state.copyWith(
          isLoading: false,
          errorMessage: 'Não foi possível enviar o e-mail de redefinição.',
        );
      }
      return false;
    } finally {
      keepAlive.close();
    }
  }
}

final authViewModelProvider =
    NotifierProvider.autoDispose<AuthViewModel, AuthState>(AuthViewModel.new);
