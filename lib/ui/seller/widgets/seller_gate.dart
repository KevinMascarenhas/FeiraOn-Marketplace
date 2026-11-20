import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../data/providers.dart';
import '../../../domain/models/store.dart';
import '../../../routing/routes.dart';
import '../../auth/widgets/verify_email_panel.dart';
import '../../core/widgets/empty_state.dart';
import '../view_models/seller_view_models.dart';

/// Só mostra [builder] para lojistas com loja cadastrada. Clientes veem
/// o convite para cadastrar a loja.
class SellerGate extends ConsumerWidget {
  const SellerGate({required this.builder, super.key});

  final Widget Function(BuildContext context, Store store) builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    if (user.isLoading && user.value == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final profile = user.value;
    if (profile == null || !profile.isSeller || profile.storeId == null) {
      return EmptyState(
        icon: Icons.storefront_outlined,
        title: 'Você ainda não tem uma loja',
        message:
            'Cadastre sua loja ou barraca e venda para todo Feira de Santana '
            'pelo FeiraOn.',
        actionLabel: 'Cadastrar minha loja',
        onAction: () => context.pushReplacement(Routes.sellerSignup),
      );
    }

    final store = ref.watch(sellerStoreProvider);
    return store.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, _) => const EmptyState(
        icon: Icons.cloud_off,
        title: 'Não foi possível carregar sua loja',
        message: 'Verifique sua conexão e tente novamente.',
      ),
      data: (data) => data == null
          ? const EmptyState(
              icon: Icons.search_off,
              title: 'Loja não encontrada',
              message: 'Fale com o suporte do FeiraOn.',
            )
          : VerifiedEmailGate(
              reason: 'Para gerenciar sua loja, confirme seu e-mail.',
              child: builder(context, data),
            ),
    );
  }
}
