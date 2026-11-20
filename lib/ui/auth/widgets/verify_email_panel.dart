import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/ui_kit.dart';
import '../view_models/email_verification_view_model.dart';

/// Mostra [child] só para quem já confirmou o e-mail; os outros veem o
/// [VerifyEmailPanel]. Usado no checkout e na área do lojista.
class VerifiedEmailGate extends ConsumerWidget {
  const VerifiedEmailGate({
    required this.child,
    this.reason = 'Para continuar, confirme seu e-mail.',
    super.key,
  });

  final Widget child;
  final String reason;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loggedIn = ref.watch(authStateProvider.select((s) => s.value != null));
    final verified = ref.watch(emailVerifiedProvider);
    if (!loggedIn || verified) return child;
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [VerifyEmailPanel(reason: reason)],
    );
  }
}

/// Cartão "Confirme seu e-mail" com reenviar e conferir.
class VerifyEmailPanel extends ConsumerWidget {
  const VerifyEmailPanel({
    this.reason = 'Confirme seu e-mail para comprar e vender no FeiraOn.',
    this.compact = false,
    super.key,
  });

  final String reason;

  /// Versão menor, para o topo do Perfil.
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(emailVerificationViewModelProvider);
    final viewModel = ref.read(emailVerificationViewModelProvider.notifier);
    final email = ref.watch(authStateProvider).value?.email ?? '';

    return AppCard(
      color: AppColors.tertiaryFixed,
      radius: AppSpacing.radiusLg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.mark_email_unread_outlined,
                color: AppColors.onTertiaryFixed,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'Confirme seu e-mail',
                  style: AppText.labelLg.copyWith(
                    color: AppColors.onTertiaryFixed,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            compact
                ? 'Enviamos um link para $email.'
                : '$reason Enviamos um link de confirmação para $email. '
                      'Abra o e-mail, toque no link e volte aqui.',
            style: AppText.bodySm.copyWith(color: AppColors.onTertiaryFixed),
          ),
          if (state.message != null) ...[
            const SizedBox(height: 6),
            Text(
              state.message!,
              style: AppText.labelMd.copyWith(
                color: state.isError ? AppColors.error : AppColors.primary,
              ),
            ),
          ],
          const SizedBox(height: 12),
          if (state.isBusy)
            const Center(child: CircularProgressIndicator())
          else
            Row(
              children: [
                Expanded(
                  child: PillButton(
                    label: 'Já confirmei',
                    icon: Icons.check,
                    height: 40,
                    onPressed: viewModel.check,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: PillButton(
                    label: 'Reenviar',
                    icon: Icons.refresh,
                    height: 40,
                    background: AppColors.surfaceCard,
                    foreground: AppColors.primary,
                    shadow: const [],
                    onPressed: viewModel.resend,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
