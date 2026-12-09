import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';
import 'ui_kit.dart';

/// Bloco branco com título, usado nos formulários (checkout, endereço,
/// painel do lojista).
class FormSection extends StatelessWidget {
  const FormSection({
    required this.title,
    required this.children,
    this.icon,
    this.trailing,
    super.key,
  });

  final String title;
  final IconData? icon;
  final Widget? trailing;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                Icon(icon, size: 20, color: AppColors.primary),
                const SizedBox(width: AppSpacing.sm),
              ],
              Expanded(child: Text(title, style: AppText.labelLg)),
              ?trailing,
            ],
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }
}

/// Campo de texto com rótulo e o visual do app.
class AppTextField extends StatelessWidget {
  const AppTextField({
    required this.label,
    this.controller,
    this.hint,
    this.keyboardType,
    this.inputFormatters,
    this.maxLines = 1,
    this.prefixText,
    this.textCapitalization = TextCapitalization.sentences,
    this.onChanged,
    this.enabled = true,
    this.helperText,
    this.errorText,
    this.suffixIcon,
    this.readOnly = false,
    this.onTap,
    super.key,
  });

  final String label;
  final TextEditingController? controller;
  final String? hint;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final int maxLines;
  final String? prefixText;
  final TextCapitalization textCapitalization;
  final ValueChanged<String>? onChanged;
  final bool enabled;

  /// Texto pequeno abaixo do campo (dica ou confirmação).
  final String? helperText;

  /// Erro abaixo do campo (borda vermelha). Tem prioridade sobre
  /// [helperText].
  final String? errorText;
  final Widget? suffixIcon;

  /// Campo só de escolha (ex.: bairro): não abre o teclado e chama [onTap].
  final bool readOnly;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        inputFormatters: inputFormatters,
        maxLines: maxLines,
        enabled: enabled,
        readOnly: readOnly,
        onTap: onTap,
        onChanged: onChanged,
        textCapitalization: textCapitalization,
        style: AppText.bodyMd,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          prefixText: prefixText,
          helperText: helperText,
          helperMaxLines: 2,
          errorText: errorText,
          errorMaxLines: 2,
          suffixIcon: suffixIcon,
          isDense: true,
          filled: true,
          fillColor: AppColors.surfacePage,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
            borderSide: const BorderSide(color: AppColors.borderSubtle),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
            borderSide: const BorderSide(color: AppColors.borderSubtle),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
            borderSide: const BorderSide(
              color: AppColors.primaryContainer,
              width: 1.5,
            ),
          ),
        ),
      ),
    );
  }
}

/// Faixa vermelha de erro (validação ou falha ao salvar).
class FormErrorBanner extends StatelessWidget {
  const FormErrorBanner({required this.message, super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.errorContainer,
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: AppColors.error, size: 20),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              message,
              style: AppText.bodySm.copyWith(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
  }
}

/// Botão principal fixo no rodapé da tela (Salvar, Confirmar pedido...).
class BottomActionBar extends StatelessWidget {
  const BottomActionBar({
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    this.caption,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool loading;

  /// Texto pequeno acima do botão (ex.: total do pedido).
  final Widget? caption;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surfaceCard,
        boxShadow: AppShadows.md,
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (caption != null) ...[caption!, const SizedBox(height: 8)],
              loading
                  ? const SizedBox(
                      height: 48,
                      child: Center(child: CircularProgressIndicator()),
                    )
                  : PillButton(
                      label: label,
                      icon: icon,
                      height: 48,
                      onPressed: onPressed,
                    ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Aceita só números, vírgula e ponto (campos de preço).
final priceInputFormatters = <TextInputFormatter>[
  FilteringTextInputFormatter.allow(RegExp(r'[0-9,.]')),
];

/// Aceita só dígitos (estoque, número, CEP).
final digitsInputFormatters = <TextInputFormatter>[
  FilteringTextInputFormatter.digitsOnly,
];
