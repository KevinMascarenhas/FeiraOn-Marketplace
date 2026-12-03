import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../data/providers.dart';
import '../../../domain/models/listings.dart';
import '../../../domain/models/price_alert.dart';
import '../../../routing/routes.dart';
import '../../../utils/formatters.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/form_widgets.dart';
import '../../core/widgets/ui_kit.dart';
import '../view_models/price_alerts_view_model.dart';

enum _SheetResult { saved, removed }

/// Abre a folha "Avise-me quando o preço cair" do produto.
///
/// O alerta fica salvo na conta, então visitantes vão primeiro para o
/// login (e voltam para o produto).
Future<void> showPriceAlertSheet(
  BuildContext context,
  WidgetRef ref,
  ProductListing listing,
) async {
  if (ref.read(authStateProvider).value == null) {
    showAppSnack(context, 'Entre na sua conta para criar alertas de preço.');
    await context.push(
      Uri(
        path: Routes.login,
        queryParameters: {'from': Routes.product(listing.id)},
      ).toString(),
    );
    return;
  }
  final result = await showModalBottomSheet<_SheetResult>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: AppColors.surfaceCard,
    builder: (context) => _PriceAlertSheet(listing: listing),
  );
  if (!context.mounted || result == null) return;
  showAppSnack(
    context,
    result == _SheetResult.saved
        ? 'Alerta salvo! Avisamos no sino quando o preço baixar.'
        : 'Alerta removido. O produto continua nos favoritos.',
  );
}

class _PriceAlertSheet extends ConsumerStatefulWidget {
  const _PriceAlertSheet({required this.listing});

  final ProductListing listing;

  @override
  ConsumerState<_PriceAlertSheet> createState() => _PriceAlertSheetState();
}

class _PriceAlertSheetState extends ConsumerState<_PriceAlertSheet> {
  late final PriceAlert? _existing = ref.read(
    priceAlertProvider(widget.listing.id),
  );
  late final _price = TextEditingController(
    text: switch (_existing?.targetPriceCents) {
      final cents? => centsToInput(cents),
      null => '',
    },
  );
  bool _saving = false;
  String? _error;

  int get _currentCents => widget.listing.priceCents;

  @override
  void dispose() {
    _price.dispose();
    super.dispose();
  }

  void _pick(int cents) => setState(() {
    _price.text = centsToInput(cents);
    _error = null;
  });

  Future<void> _save() async {
    final cents = parseCents(_price.text);
    if (cents == null || cents <= 0) {
      setState(() => _error = 'Informe o preço que você quer pagar.');
      return;
    }
    if (cents >= _currentCents) {
      setState(
        () => _error =
            'O produto já custa ${formatPrice(_currentCents)}. '
            'Escolha um valor abaixo do preço atual.',
      );
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final error = await ref
        .read(priceAlertsViewModelProvider.notifier)
        .save(widget.listing.id, cents);
    if (!mounted) return;
    if (error != null) {
      setState(() {
        _saving = false;
        _error = error;
      });
      return;
    }
    Navigator.pop(context, _SheetResult.saved);
  }

  Future<void> _remove() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    final error = await ref
        .read(priceAlertsViewModelProvider.notifier)
        .remove(widget.listing.id);
    if (!mounted) return;
    if (error != null) {
      setState(() {
        _saving = false;
        _error = error;
      });
      return;
    }
    Navigator.pop(context, _SheetResult.removed);
  }

  @override
  Widget build(BuildContext context) {
    final suggestions = PriceAlert.suggestions(_currentCents);
    final typed = parseCents(_price.text);

    return Padding(
      // Sobe junto com o teclado.
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.margin,
          0,
          AppSpacing.margin,
          AppSpacing.md,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Avise-me quando o preço cair', style: AppText.headlineMd),
            Text(
              widget.listing.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.bodyMd.copyWith(color: AppColors.textSecondary),
            ),
            const SizedBox(height: AppSpacing.md),
            Text.rich(
              TextSpan(
                children: [
                  const TextSpan(text: 'Preço atual: '),
                  TextSpan(
                    text: formatPrice(_currentCents),
                    style: AppText.labelLg.copyWith(color: AppColors.primary),
                  ),
                ],
              ),
              style: AppText.bodyMd,
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              label: 'Me avise quando custar até',
              controller: _price,
              prefixText: r'R$ ',
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: priceInputFormatters,
              onChanged: (_) => setState(() => _error = null),
            ),
            if (suggestions.isNotEmpty) ...[
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  for (final cents in suggestions)
                    FilterChipButton(
                      label:
                          '${formatPrice(cents)} '
                          '(-${((1 - cents / _currentCents) * 100).round()}%)',
                      selected: typed == cents,
                      shadow: const [],
                      unselectedColor: AppColors.surfaceContainer,
                      onTap: () => _pick(cents),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
            if (_error != null) ...[
              Text(
                _error!,
                style: AppText.bodySm.copyWith(color: AppColors.error),
              ),
              const SizedBox(height: AppSpacing.xs),
            ],
            const SizedBox(height: AppSpacing.sm),
            PillButton(
              label: _saving
                  ? 'Salvando...'
                  : _existing == null
                  ? 'Criar alerta'
                  : 'Atualizar alerta',
              icon: Icons.notifications_active_outlined,
              height: 48,
              radius: AppSpacing.radiusMd,
              style: AppText.labelLg,
              onPressed: _saving ? null : _save,
            ),
            if (_existing != null) ...[
              const SizedBox(height: AppSpacing.xs),
              TextButton(
                onPressed: _saving ? null : _remove,
                child: const Text('Remover alerta'),
              ),
            ],
            const SizedBox(height: AppSpacing.sm),
            Text(
              'O aviso chega no sino de notificações do FeiraOn, com o app '
              'aberto ou na próxima vez que você entrar. O produto fica '
              'salvo nos seus favoritos.',
              textAlign: TextAlign.center,
              style: AppText.bodySm.copyWith(color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

/// Selo "Alerta: até R$ X" (card de Favoritos). Toque abre a folha para
/// criar, mudar ou remover o alerta.
class PriceAlertChip extends ConsumerWidget {
  const PriceAlertChip({required this.listing, this.compact = false, super.key});

  final ProductListing listing;

  /// Versão menor, para o card de Favoritos.
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final alert = ref.watch(priceAlertProvider(listing.id));
    final reached =
        alert != null && listing.priceCents <= alert.targetPriceCents;
    final label = alert == null
        ? 'Avise-me quando o preço cair'
        : reached
        ? 'Chegou ao seu alerta (até ${formatPrice(alert.targetPriceCents)})'
        : 'Alerta: até ${formatPrice(alert.targetPriceCents)}';
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: () => showPriceAlertSheet(context, ref, listing),
      child: Pill(
        label: label,
        icon: alert == null
            ? Icons.notifications_none
            : Icons.notifications_active,
        background: alert == null
            ? AppColors.surfaceContainer
            : AppColors.secondaryContainer.withValues(alpha: 0.6),
        foreground: alert == null
            ? AppColors.onSurfaceVariant
            : AppColors.primary,
        style: compact ? null : AppText.labelMd,
        padding: compact
            ? const EdgeInsets.symmetric(horizontal: 8, vertical: 2)
            : const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      ),
    );
  }
}

/// Botão grande do alerta de preço, sozinho numa linha (página do produto).
/// Sem alerta: "Avise-me quando o preço cair". Com alerta: mostra o preço
/// alvo; o toque abre a folha para mudar ou remover.
class PriceAlertButton extends ConsumerWidget {
  const PriceAlertButton({required this.listing, super.key});

  final ProductListing listing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final alert = ref.watch(priceAlertProvider(listing.id));
    final reached =
        alert != null && listing.priceCents <= alert.targetPriceCents;
    final title = alert == null
        ? 'Avise-me quando o preço cair'
        : reached
        ? 'O preço chegou ao seu alerta!'
        : 'Alerta ativo: até ${formatPrice(alert.targetPriceCents)}';
    final subtitle = alert == null
        ? 'Escolha um preço e receba um aviso no app'
        : reached
        ? 'Alerta de até ${formatPrice(alert.targetPriceCents)}. '
              'Toque para mudar ou remover'
        : 'Toque para mudar ou remover';
    final shape = BorderRadius.circular(AppSpacing.radiusMd);
    return Material(
      color: alert == null
          ? AppColors.surfaceCard
          : AppColors.secondaryContainer.withValues(alpha: 0.6),
      shape: RoundedRectangleBorder(
        borderRadius: shape,
        side: const BorderSide(color: AppColors.primary, width: 1.5),
      ),
      child: InkWell(
        borderRadius: shape,
        onTap: () => showPriceAlertSheet(context, ref, listing),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  alert == null
                      ? Icons.notifications_none
                      : Icons.notifications_active,
                  color: AppColors.onPrimary,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppText.labelLg.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: AppText.bodySm.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.primary),
            ],
          ),
        ),
      ),
    );
  }
}
