import 'dart:async';

import 'package:feiraon/data/providers.dart';
import 'package:feiraon/data/repositories/auth_repository.dart';
import 'package:feiraon/domain/models/app_user.dart';
import 'package:feiraon/ui/auth/view_models/auth_view_model.dart';
import 'package:feiraon/utils/app_exception.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeAuthRepository implements AuthRepository {
  AppException? errorToThrow;
  Completer<void>? pendingAction;

  String? lastSignInEmail;
  String? lastSignInPassword;

  String? lastSignUpName;
  String? lastSignUpEmail;
  String? lastSignUpPassword;
  String? lastSignUpPhone;

  String? lastResetEmail;
  int signInCalls = 0;
  int signUpCalls = 0;
  int resetCalls = 0;

  @override
  String? currentUserId;

  @override
  Stream<User?> authStateChanges() => const Stream.empty();

  @override
  Stream<AppUser?> watchUser(String uid) => const Stream.empty();

  Future<void> _execute() async {
    if (pendingAction != null) {
      await pendingAction!.future;
    }
    if (errorToThrow != null) {
      throw errorToThrow!;
    }
  }

  @override
  Future<void> signIn({required String email, required String password}) async {
    signInCalls++;
    lastSignInEmail = email;
    lastSignInPassword = password;
    await _execute();
    currentUserId = 'uid-fake';
  }

  @override
  Future<void> signUp({
    required String name,
    required String email,
    required String password,
    String? phone,
  }) async {
    signUpCalls++;
    lastSignUpName = name;
    lastSignUpEmail = email;
    lastSignUpPassword = password;
    lastSignUpPhone = phone;
    await _execute();
    currentUserId = 'uid-fake';
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    resetCalls++;
    lastResetEmail = email;
    await _execute();
  }

  @override
  bool isEmailVerified = false;

  @override
  Future<void> sendEmailVerification() async {}

  @override
  Future<bool> refreshEmailVerification() async => isEmailVerified;

  @override
  Future<void> signOut() async {
    currentUserId = null;
  }
}

void main() {
  late FakeAuthRepository fakeAuthRepository;
  late ProviderContainer container;

  setUp(() {
    fakeAuthRepository = FakeAuthRepository();
    container = ProviderContainer(
      overrides: [authRepositoryProvider.overrideWithValue(fakeAuthRepository)],
    );
    // Mantém o provider autoDispose ativo durante cada teste.
    container.listen(authViewModelProvider, (_, _) {});
  });

  tearDown(() {
    container.dispose();
  });

  group('AuthViewModel - Estado inicial e abas', () {
    test('inicia na aba Entrar, sem loading e sem mensagens', () {
      final state = container.read(authViewModelProvider);
      expect(state.currentTab, AuthTab.signIn);
      expect(state.isLoading, isFalse);
      expect(state.errorMessage, isNull);
      expect(state.infoMessage, isNull);
    });

    test('setTab alterna a aba e limpa mensagens de erro/info', () async {
      final vm = container.read(authViewModelProvider.notifier);

      await vm.signIn(email: 'invalido', password: '123');
      expect(container.read(authViewModelProvider).errorMessage, isNotNull);

      vm.setTab(AuthTab.signUp);
      final state = container.read(authViewModelProvider);
      expect(state.currentTab, AuthTab.signUp);
      expect(state.errorMessage, isNull);
      expect(state.infoMessage, isNull);
    });
  });

  group('AuthViewModel - Validação local', () {
    test(
      'signIn rejeita e-mail vazio ou inválido sem chamar repositório',
      () async {
        final vm = container.read(authViewModelProvider.notifier);

        final result = await vm.signIn(
          email: 'email-invalido',
          password: '123456',
        );

        expect(result, isFalse);
        expect(
          container.read(authViewModelProvider).errorMessage,
          'Informe um e-mail válido.',
        );
        expect(fakeAuthRepository.signInCalls, 0);
      },
    );

    test('signIn rejeita senha com menos de 6 caracteres', () async {
      final vm = container.read(authViewModelProvider.notifier);

      final result = await vm.signIn(
        email: 'cliente@feiraon.com',
        password: '12345',
      );

      expect(result, isFalse);
      expect(
        container.read(authViewModelProvider).errorMessage,
        'A senha deve ter no mínimo 6 caracteres.',
      );
      expect(fakeAuthRepository.signInCalls, 0);
    });

    test('signUp exige nome obrigatório', () async {
      final vm = container.read(authViewModelProvider.notifier);

      final result = await vm.signUp(
        name: '   ',
        email: 'cliente@feiraon.com',
        password: '123456',
        confirmPassword: '123456',
      );

      expect(result, isFalse);
      expect(
        container.read(authViewModelProvider).errorMessage,
        'O nome é obrigatório.',
      );
      expect(fakeAuthRepository.signUpCalls, 0);
    });

    test('signUp exige senhas iguais', () async {
      final vm = container.read(authViewModelProvider.notifier);

      final result = await vm.signUp(
        name: 'Maria da Silva',
        email: 'maria@feiraon.com',
        password: '123456',
        confirmPassword: '654321',
      );

      expect(result, isFalse);
      expect(
        container.read(authViewModelProvider).errorMessage,
        'As senhas não coincidem.',
      );
      expect(fakeAuthRepository.signUpCalls, 0);
    });

    test('sendPasswordReset valida o e-mail antes de enviar', () async {
      final vm = container.read(authViewModelProvider.notifier);

      final result = await vm.sendPasswordReset(email: '');

      expect(result, isFalse);
      expect(
        container.read(authViewModelProvider).errorMessage,
        'Informe um e-mail válido.',
      );
      expect(fakeAuthRepository.resetCalls, 0);
    });
  });

  group('AuthViewModel - Sucesso e Loading', () {
    test(
      'signIn ativa isLoading durante a chamada e conclui com sucesso',
      () async {
        fakeAuthRepository.pendingAction = Completer<void>();
        final vm = container.read(authViewModelProvider.notifier);

        final future = vm.signIn(
          email: '  cliente@feiraon.com  ',
          password: '123456',
        );

        expect(container.read(authViewModelProvider).isLoading, isTrue);

        fakeAuthRepository.pendingAction!.complete();
        final result = await future;

        expect(result, isTrue);
        final state = container.read(authViewModelProvider);
        expect(state.isLoading, isFalse);
        expect(state.errorMessage, isNull);
        expect(fakeAuthRepository.lastSignInEmail, 'cliente@feiraon.com');
        expect(fakeAuthRepository.lastSignInPassword, '123456');
      },
    );

    test(
      'signUp cria conta com WhatsApp opcional preenchido ou vazio',
      () async {
        final vm = container.read(authViewModelProvider.notifier);

        final resultWithPhone = await vm.signUp(
          name: '  João Feirense ',
          email: ' joao@feiraon.com ',
          whatsapp: ' (75) 99999-0000 ',
          password: '123456',
          confirmPassword: '123456',
        );

        expect(resultWithPhone, isTrue);
        expect(fakeAuthRepository.lastSignUpName, 'João Feirense');
        expect(fakeAuthRepository.lastSignUpEmail, 'joao@feiraon.com');
        expect(fakeAuthRepository.lastSignUpPhone, '(75) 99999-0000');

        final resultWithoutPhone = await vm.signUp(
          name: 'Ana',
          email: 'ana@feiraon.com',
          whatsapp: '   ',
          password: '123456',
          confirmPassword: '123456',
        );

        expect(resultWithoutPhone, isTrue);
        expect(fakeAuthRepository.lastSignUpPhone, isNull);
      },
    );

    test(
      'sendPasswordReset envia e-mail e define infoMessage de confirmação',
      () async {
        final vm = container.read(authViewModelProvider.notifier);

        final result = await vm.sendPasswordReset(
          email: ' cliente@feiraon.com ',
        );

        expect(result, isTrue);
        final state = container.read(authViewModelProvider);
        expect(state.isLoading, isFalse);
        expect(state.errorMessage, isNull);
        expect(
          state.infoMessage,
          'E-mail de redefinição de senha enviado com sucesso.',
        );
        expect(fakeAuthRepository.lastResetEmail, 'cliente@feiraon.com');
      },
    );
  });

  group('AuthViewModel - Erros (AppException)', () {
    test('signIn captura AppException e expõe mensagem em português', () async {
      fakeAuthRepository.errorToThrow = const AppException(
        'E-mail ou senha incorretos.',
      );
      final vm = container.read(authViewModelProvider.notifier);

      final result = await vm.signIn(
        email: 'cliente@feiraon.com',
        password: '123456',
      );

      expect(result, isFalse);
      final state = container.read(authViewModelProvider);
      expect(state.isLoading, isFalse);
      expect(state.errorMessage, 'E-mail ou senha incorretos.');
    });

    test('signUp captura AppException de e-mail já cadastrado', () async {
      fakeAuthRepository.errorToThrow = const AppException(
        'Este e-mail já está cadastrado.',
      );
      final vm = container.read(authViewModelProvider.notifier);

      final result = await vm.signUp(
        name: 'Maria',
        email: 'maria@feiraon.com',
        password: '123456',
        confirmPassword: '123456',
      );

      expect(result, isFalse);
      final state = container.read(authViewModelProvider);
      expect(state.isLoading, isFalse);
      expect(state.errorMessage, 'Este e-mail já está cadastrado.');
    });

    test('sendPasswordReset captura AppException quando falha', () async {
      fakeAuthRepository.errorToThrow = const AppException(
        'Sem conexão. Verifique sua internet.',
      );
      final vm = container.read(authViewModelProvider.notifier);

      final result = await vm.sendPasswordReset(email: 'maria@feiraon.com');

      expect(result, isFalse);
      final state = container.read(authViewModelProvider);
      expect(state.isLoading, isFalse);
      expect(state.errorMessage, 'Sem conexão. Verifique sua internet.');
    });
  });
}
