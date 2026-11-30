import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../routing/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/ui_kit.dart';
import '../view_models/profile_view_model.dart';

/// Fluxo de sair da conta:
/// 1. Pop-up de confirmação.
/// 2. Aviso de "Saindo..." enquanto o Firebase encerra a sessão.
/// 3. Volta para a aba Início e mostra um pop-up confirmando que o usuário
///    saiu, com atalho para entrar de novo.
Future<void> runSignOutFlow(
  BuildContext context,
  WidgetRef ref, {
  required String userName,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => const _ConfirmSignOutDialog(),
  );
  if (confirmed != true || !context.mounted) return;

  // Bloqueia a tela enquanto a sessão é encerrada.
  final rootNavigator = Navigator.of(context, rootNavigator: true);
  unawaited(
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) =>
          const PopScope(canPop: false, child: _SigningOutDialog()),
    ),
  );

  Object? failure;
  try {
    await ref.read(profileActionsProvider).signOut();
  } catch (error) {
    failure = error;
  }
  if (rootNavigator.mounted) rootNavigator.pop();
  if (!context.mounted) return;

  if (failure != null) {
    showAppSnack(
      context,
      'Não foi possível sair da conta agora. Tente de novo.',
    );
    return;
  }

  // Direciona para o Início, já como visitante.
  context.go(Routes.home);
  await WidgetsBinding.instance.endOfFrame;
  if (!context.mounted) return;

  final wantsLogin = await showDialog<bool>(
    context: context,
    builder: (_) => _SignedOutDialog(firstName: _firstName(userName)),
  );
  if (wantsLogin == true && context.mounted) {
    unawaited(context.push(Routes.login));
  }
}

String _firstName(String name) => name.trim().split(RegExp(r'\s+')).first;

class _ConfirmSignOutDialog extends StatelessWidget {
  const _ConfirmSignOutDialog();

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      icon: const Icon(Icons.logout, color: AppColors.error, size: 36),
      title: const Text('Sair da sua conta?', textAlign: TextAlign.center),
      content: const Text(
        'Você poderá continuar navegando como visitante. Para comprar e '
        'acompanhar seus pedidos, será preciso entrar de novo.',
        textAlign: TextAlign.center,
      ),
      actionsAlignment: MainAxisAlignment.center,
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancelar'),
        ),
        // Ação destrutiva: borda vermelha + ícone.
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.error,
            side: const BorderSide(color: AppColors.error, width: 1.5),
            minimumSize: const Size(0, 44),
          ),
          onPressed: () => Navigator.pop(context, true),
          icon: const Icon(Icons.logout, size: 18),
          label: const Text('Sair'),
        ),
      ],
    );
  }
}

class _SigningOutDialog extends StatelessWidget {
  const _SigningOutDialog();

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.lg,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              width: 28,
              height: 28,
              child: CircularProgressIndicator(strokeWidth: 3),
            ),
            const SizedBox(width: AppSpacing.md),
            Text('Saindo da conta...', style: AppText.labelLg),
          ],
        ),
      ),
    );
  }
}

class _SignedOutDialog extends StatelessWidget {
  const _SignedOutDialog({required this.firstName});

  final String firstName;

  @override
  Widget build(BuildContext context) {
    final greeting = firstName.isEmpty ? 'Até logo!' : 'Até logo, $firstName!';
    return AlertDialog(
      icon: Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          color: AppColors.secondaryContainer,
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.primary, width: 2),
        ),
        child: const Icon(Icons.check, color: AppColors.primary, size: 30),
      ),
      title: Text(greeting, textAlign: TextAlign.center),
      content: const Text(
        'Você saiu da sua conta e agora está navegando como visitante.',
        textAlign: TextAlign.center,
      ),
      actionsAlignment: MainAxisAlignment.center,
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Entrar de novo'),
        ),
        FilledButton(
          // O tema usa largura infinita; no pop-up o botão fica compacto.
          style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Continuar navegando'),
        ),
      ],
    );
  }
}
