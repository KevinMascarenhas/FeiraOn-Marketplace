import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/models/review.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/ui_kit.dart';
import '../view_models/reviews_view_model.dart';
import 'review_widgets.dart';

/// Abre o formulário de avaliação (nota + comentário) do produto/loja.
/// A avaliação fica ligada ao pedido entregue que o usuário ainda não
/// avaliou (`ReviewsData.pendingOrder`).
Future<void> showWriteReviewSheet(
  BuildContext context, {
  required ReviewSubject subject,
  required String subjectName,
}) async {
  final sent = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: AppColors.surfaceCard,
    builder: (context) =>
        _WriteReviewSheet(subject: subject, subjectName: subjectName),
  );
  if (sent == true && context.mounted) {
    showAppSnack(context, 'Obrigado! Sua avaliação foi publicada.');
  }
}

class _WriteReviewSheet extends ConsumerWidget {
  const _WriteReviewSheet({required this.subject, required this.subjectName});

  final ReviewSubject subject;
  final String subjectName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(reviewComposerViewModelProvider(subject));
    final viewModel = ref.read(
      reviewComposerViewModelProvider(subject).notifier,
    );
    final isStore = subject.target == ReviewTarget.store;

    Future<void> submit() async {
      final ok = await viewModel.submit();
      if (ok && context.mounted) Navigator.pop(context, true);
    }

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
            Text(
              isStore ? 'Avaliar loja' : 'Avaliar produto',
              style: AppText.headlineMd,
            ),
            Text(
              subjectName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.bodyMd.copyWith(color: AppColors.textSecondary),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              isStore
                  ? 'Como foi sua experiência com a loja?'
                  : 'O que achou do produto?',
              textAlign: TextAlign.center,
              style: AppText.labelLg,
            ),
            const SizedBox(height: AppSpacing.sm),
            StarRatingInput(value: state.rating, onChanged: viewModel.setRating),
            const SizedBox(height: AppSpacing.lg),
            TextField(
              onChanged: viewModel.setComment,
              minLines: 3,
              maxLines: 6,
              maxLength: ReviewComposerState.maxComment,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: 'Comentário (opcional)',
                alignLabelWithHint: true,
                hintText: isStore
                    ? 'Atendimento, prazo de entrega, retirada...'
                    : 'Qualidade, tamanho, se chegou como na foto...',
              ),
            ),
            if (state.error != null) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                state.error!,
                style: AppText.bodySm.copyWith(color: AppColors.error),
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            PillButton(
              label: state.isSaving ? 'Enviando...' : 'Publicar avaliação',
              icon: Icons.send_outlined,
              height: 48,
              radius: AppSpacing.radiusMd,
              style: AppText.labelLg,
              onPressed: state.isSaving ? null : submit,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'A avaliação aparece com seu primeiro nome e não pode ser '
              'editada depois.',
              textAlign: TextAlign.center,
              style: AppText.bodySm.copyWith(color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}
