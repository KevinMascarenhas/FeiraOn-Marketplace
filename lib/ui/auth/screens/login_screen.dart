import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../routing/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/feiraon_logo.dart';
import '../../core/widgets/ui_kit.dart';
import '../view_models/auth_view_model.dart';

/// Tela de autenticação (`/login`) com abas "Entrar" e "Criar conta".
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({this.redirectTo, super.key});

  /// Rota de destino após autenticar (vinda de `?from=`, ex.: `/checkout`).
  final String? redirectTo;

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _whatsappController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _whatsappController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _navigateAfterAuth() {
    if (!mounted) return;
    final from = widget.redirectTo;
    final target = (from != null && from.startsWith('/')) ? from : Routes.home;
    context.go(target);
  }

  Future<void> _submitSignIn() async {
    FocusScope.of(context).unfocus();
    final success = await ref
        .read(authViewModelProvider.notifier)
        .signIn(
          email: _emailController.text,
          password: _passwordController.text,
        );
    if (success && mounted) {
      showAppSnack(context, 'Bem-vindo de volta ao FeiraOn!');
      _navigateAfterAuth();
    }
  }

  Future<void> _submitSignUp() async {
    FocusScope.of(context).unfocus();
    final success = await ref
        .read(authViewModelProvider.notifier)
        .signUp(
          name: _nameController.text,
          email: _emailController.text,
          whatsapp: _whatsappController.text,
          password: _passwordController.text,
          confirmPassword: _confirmPasswordController.text,
        );
    if (success && mounted) {
      showAppSnack(context, 'Conta criada com sucesso!');
      _navigateAfterAuth();
    }
  }

  Future<void> _handleForgotPassword() async {
    FocusScope.of(context).unfocus();
    final success = await ref
        .read(authViewModelProvider.notifier)
        .sendPasswordReset(email: _emailController.text);
    if (success && mounted) {
      showAppSnack(
        context,
        'E-mail de redefinição de senha enviado com sucesso.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authViewModelProvider);
    final viewModel = ref.read(authViewModelProvider.notifier);
    final isSignIn = authState.currentTab == AuthTab.signIn;
    final hasRedirect =
        widget.redirectTo != null && widget.redirectTo!.isNotEmpty;

    return Scaffold(
      appBar: AppTopBar(
        title: isSignIn ? 'Entrar' : 'Criar conta',
        eyebrow: 'CONTA FEIRAON',
        showBack: true,
        showNotifications: false,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.margin,
            AppSpacing.md,
            AppSpacing.margin,
            AppSpacing.xl,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _HeaderBanner(isSignIn: isSignIn, hasRedirect: hasRedirect),
              const SizedBox(height: AppSpacing.md),
              _AuthTabSelector(
                currentTab: authState.currentTab,
                enabled: !authState.isLoading,
                onChanged: viewModel.setTab,
              ),
              const SizedBox(height: AppSpacing.md),
              if (authState.errorMessage != null) ...[
                _FeedbackBanner(
                  message: authState.errorMessage!,
                  icon: Icons.error_outline,
                  backgroundColor: AppColors.surfaceContainerLow,
                  borderColor: AppColors.error,
                  textColor: AppColors.error,
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              if (authState.infoMessage != null) ...[
                _FeedbackBanner(
                  message: authState.infoMessage!,
                  icon: Icons.check_circle_outline,
                  backgroundColor: AppColors.secondaryContainer,
                  borderColor: AppColors.primary,
                  textColor: AppColors.onSecondaryContainer,
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              AppCard(
                radius: AppSpacing.radiusLg,
                padding: const EdgeInsets.all(AppSpacing.md),
                shadow: AppShadows.md,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (!isSignIn) ...[
                      const _FieldLabel(label: 'Nome completo'),
                      const SizedBox(height: AppSpacing.xs),
                      TextField(
                        key: const Key('auth_name_field'),
                        controller: _nameController,
                        enabled: !authState.isLoading,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.name],
                        decoration: const InputDecoration(
                          hintText: 'Ex.: Maria da Silva',
                          prefixIcon: Icon(Icons.person_outline),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ],
                    const _FieldLabel(label: 'E-mail'),
                    const SizedBox(height: AppSpacing.xs),
                    TextField(
                      key: const Key('auth_email_field'),
                      controller: _emailController,
                      enabled: !authState.isLoading,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.email],
                      decoration: const InputDecoration(
                        hintText: 'seuemail@exemplo.com',
                        prefixIcon: Icon(Icons.email_outlined),
                      ),
                    ),
                    if (!isSignIn) ...[
                      const SizedBox(height: AppSpacing.md),
                      const _FieldLabel(
                        label: 'WhatsApp',
                        optional: true,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      TextField(
                        key: const Key('auth_whatsapp_field'),
                        controller: _whatsappController,
                        enabled: !authState.isLoading,
                        keyboardType: TextInputType.phone,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.telephoneNumber],
                        decoration: const InputDecoration(
                          hintText: '(75) 99999-9999',
                          prefixIcon: Icon(Icons.phone_outlined),
                        ),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.md),
                    const _FieldLabel(label: 'Senha'),
                    const SizedBox(height: AppSpacing.xs),
                    TextField(
                      key: const Key('auth_password_field'),
                      controller: _passwordController,
                      enabled: !authState.isLoading,
                      obscureText: _obscurePassword,
                      textInputAction: isSignIn
                          ? TextInputAction.done
                          : TextInputAction.next,
                      autofillHints: [
                        if (isSignIn)
                          AutofillHints.password
                        else
                          AutofillHints.newPassword,
                      ],
                      onSubmitted: isSignIn ? (_) => _submitSignIn() : null,
                      decoration: InputDecoration(
                        hintText: 'Mínimo de 6 caracteres',
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          tooltip: _obscurePassword
                              ? 'Mostrar senha'
                              : 'Ocultar senha',
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                          ),
                          onPressed: () => setState(
                            () => _obscurePassword = !_obscurePassword,
                          ),
                        ),
                      ),
                    ),
                    if (isSignIn) ...[
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          key: const Key('auth_forgot_password_button'),
                          onPressed: authState.isLoading
                              ? null
                              : _handleForgotPassword,
                          child: Text(
                            'Esqueci minha senha',
                            style: AppText.labelMd.copyWith(
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ),
                    ] else ...[
                      const SizedBox(height: AppSpacing.md),
                      const _FieldLabel(label: 'Confirmar senha'),
                      const SizedBox(height: AppSpacing.xs),
                      TextField(
                        key: const Key('auth_confirm_password_field'),
                        controller: _confirmPasswordController,
                        enabled: !authState.isLoading,
                        obscureText: _obscureConfirmPassword,
                        textInputAction: TextInputAction.done,
                        autofillHints: const [AutofillHints.newPassword],
                        onSubmitted: (_) => _submitSignUp(),
                        decoration: InputDecoration(
                          hintText: 'Repita sua senha',
                          prefixIcon: const Icon(Icons.lock_reset_outlined),
                          suffixIcon: IconButton(
                            tooltip: _obscureConfirmPassword
                                ? 'Mostrar confirmação'
                                : 'Ocultar confirmação',
                            icon: Icon(
                              _obscureConfirmPassword
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                            onPressed: () => setState(
                              () => _obscureConfirmPassword =
                                  !_obscureConfirmPassword,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                    ],
                    if (isSignIn) const SizedBox(height: AppSpacing.xs),
                    FilledButton(
                      key: const Key('auth_submit_button'),
                      onPressed: authState.isLoading
                          ? null
                          : (isSignIn ? _submitSignIn : _submitSignUp),
                      child: authState.isLoading
                          ? Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.2,
                                    color: AppColors.onPrimary,
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Text(
                                  isSignIn ? 'Entrando...' : 'Criando conta...',
                                ),
                              ],
                            )
                          : Text(isSignIn ? 'Entrar' : 'Criar conta'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Center(
                child: TextButton(
                  onPressed: authState.isLoading
                      ? null
                      : () => viewModel.setTab(
                          isSignIn ? AuthTab.signUp : AuthTab.signIn,
                        ),
                  child: Text.rich(
                    TextSpan(
                      text: isSignIn
                          ? 'Ainda não tem conta? '
                          : 'Já possui uma conta? ',
                      style: AppText.bodyMd.copyWith(
                        color: AppColors.textSecondary,
                      ),
                      children: [
                        TextSpan(
                          text: isSignIn ? 'Criar conta' : 'Entrar',
                          style: AppText.labelLg.copyWith(
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeaderBanner extends StatelessWidget {
  const _HeaderBanner({required this.isSignIn, required this.hasRedirect});

  final bool isSignIn;
  final bool hasRedirect;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      radius: AppSpacing.radiusLg,
      color: AppColors.surfaceContainerLow,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const FeiraOnLogo(height: 36, showSlogan: false),
              const Spacer(),
              Pill(
                label: hasRedirect ? 'Quase lá!' : 'Feira de Santana',
                icon: hasRedirect
                    ? Icons.shopping_bag_outlined
                    : Icons.storefront_outlined,
                background: hasRedirect
                    ? AppColors.tertiaryFixed
                    : AppColors.secondaryContainer,
                foreground: hasRedirect
                    ? AppColors.onTertiaryFixed
                    : AppColors.onSecondaryContainer,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            isSignIn
                ? 'Acesse sua conta no FeiraOn'
                : 'Crie sua conta gratuita',
            style: AppText.headlineMd.copyWith(color: AppColors.onSurface),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            hasRedirect
                ? 'Identifique-se para concluir sua reserva e combinar a entrega ou retirada com o lojista.'
                : 'Reserve produtos das bancas e lojas de Feira de Santana e acompanhe seus pedidos.',
            style: AppText.bodyMd.copyWith(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _AuthTabSelector extends StatelessWidget {
  const _AuthTabSelector({
    required this.currentTab,
    required this.enabled,
    required this.onChanged,
  });

  final AuthTab currentTab;
  final bool enabled;
  final ValueChanged<AuthTab> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xs),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainer,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      ),
      child: Row(
        children: [
          Expanded(
            child: _TabOption(
              key: const Key('auth_tab_sign_in'),
              label: 'Entrar',
              selected: currentTab == AuthTab.signIn,
              onTap: enabled ? () => onChanged(AuthTab.signIn) : null,
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: _TabOption(
              key: const Key('auth_tab_sign_up'),
              label: 'Criar conta',
              selected: currentTab == AuthTab.signUp,
              onTap: enabled ? () => onChanged(AuthTab.signUp) : null,
            ),
          ),
        ],
      ),
    );
  }
}

class _TabOption extends StatelessWidget {
  const _TabOption({
    required this.label,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppSpacing.radiusSm);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: selected ? AppShadows.sm : const [],
      ),
      child: Material(
        color: selected ? AppColors.primaryContainer : Colors.transparent,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Center(
              child: Text(
                label,
                style: AppText.labelLg.copyWith(
                  color: selected
                      ? AppColors.onPrimary
                      : AppColors.onSurfaceVariant,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel({required this.label, this.optional = false});

  final String label;
  final bool optional;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          label,
          style: AppText.labelLg.copyWith(color: AppColors.onSurface),
        ),
        if (optional) ...[
          const SizedBox(width: AppSpacing.xs),
          Text(
            '(opcional)',
            style: AppText.bodySm.copyWith(color: AppColors.textSecondary),
          ),
        ],
      ],
    );
  }
}

class _FeedbackBanner extends StatelessWidget {
  const _FeedbackBanner({
    required this.message,
    required this.icon,
    required this.backgroundColor,
    required this.borderColor,
    required this.textColor,
  });

  final String message;
  final IconData icon;
  final Color backgroundColor;
  final Color borderColor;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        children: [
          Icon(icon, color: textColor, size: 20),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              message,
              style: AppText.bodyMd.copyWith(
                color: textColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
