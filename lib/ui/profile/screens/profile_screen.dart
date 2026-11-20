import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../routing/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/listing_actions.dart';
import '../../core/widgets/net_image.dart';
import '../../core/widgets/ui_kit.dart';
import '../../favorites/view_models/favorites_view_model.dart';
import '../view_models/profile_view_model.dart';

/// Protótipo: "Perfil — FeiraOn".
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileViewModelProvider);
    final favoritesCount = ref.watch(
      favoritesViewModelProvider.select(
        (f) => f.productIds.length + f.storeIds.length,
      ),
    );

    return Scaffold(
      appBar: AppTopBar(title: 'Perfil', avatarUrl: profile.photoUrl),
      body: ListView(
        padding: const EdgeInsets.only(bottom: AppSpacing.lg),
        children: [
          // Faixa verde + card do usuário sobreposto.
          Stack(
            children: [
              const _GreenHeader(),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.margin,
                  120,
                  AppSpacing.margin,
                  0,
                ),
                child: _UserCard(profile: profile),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Padding(
            padding: AppSpacing.horizontal,
            child: _Stats(profile: profile),
          ),
          const SizedBox(height: 20),
          Padding(
            padding: AppSpacing.horizontal,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text(
                    'MINHA CONTA & ATIVIDADES',
                    style: AppText.labelMd.copyWith(
                      color: AppColors.textSecondary,
                      letterSpacing: 1,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                _MenuItem(
                  icon: Icons.receipt_long_outlined,
                  title: 'Meus pedidos',
                  subtitle: profile.ordersInProgress == 0
                      ? 'Nenhum pedido em andamento'
                      : profile.ordersInProgress == 1
                      ? '1 pedido em andamento'
                      : '${profile.ordersInProgress} pedidos em andamento',
                  trailing: profile.ordersInProgress == 0
                      ? null
                      : const Pill(
                          label: 'Em andamento',
                          padding: EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                        ),
                  onTap: () => context.go(Routes.orders),
                ),
                _MenuItem(
                  icon: Icons.favorite,
                  iconColor: AppColors.statusAlert,
                  title: 'Meus favoritos',
                  subtitle: 'Itens salvos de lojas de FSA',
                  trailing: Container(
                    width: 24,
                    height: 24,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      color: AppColors.surfaceContainerHighest,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '$favoritesCount',
                      style: AppText.labelSm.copyWith(
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  ),
                  onTap: () => context.go(Routes.favorites),
                ),
                _MenuItem(
                  icon: Icons.map_outlined,
                  title: 'Meus endereços',
                  subtitle: profile.isGuest
                      ? 'Entre para salvar seus endereços'
                      : profile.addressSummary ?? 'Nenhum endereço salvo',
                  trailing: profile.isGuest
                      ? null
                      : Text(
                          profile.addressCount == 1
                              ? '1 salvo'
                              : '${profile.addressCount} salvos',
                          style: AppText.labelSm.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                  onTap: () => _openOrLogin(context, profile, Routes.addresses),
                ),
                _MenuItem(
                  icon: Icons.storefront_outlined,
                  iconColor: AppColors.tertiary,
                  title: profile.isSeller
                      ? 'Painel do vendedor'
                      : 'Quero vender no FeiraOn',
                  subtitle: profile.isSeller
                      ? 'Pedidos, produtos e ofertas da sua loja'
                      : 'Cadastre sua loja ou barraca',
                  trailing: profile.isSeller
                      ? const Pill(
                          label: 'Lojista',
                          padding: EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                        )
                      : null,
                  onTap: () => _openOrLogin(
                    context,
                    profile,
                    profile.isSeller ? Routes.seller : Routes.sellerSignup,
                  ),
                ),
                _MenuItem(
                  icon: Icons.notifications_active_outlined,
                  iconColor: AppColors.tertiary,
                  title: 'Notificações',
                  subtitle: 'Alertas de promoções do comércio feirense',
                  trailing: Container(
                    width: 10,
                    height: 10,
                    decoration: const BoxDecoration(
                      color: AppColors.statusAlert,
                      shape: BoxShape.circle,
                    ),
                  ),
                  onTap: () =>
                      showComingSoon(context, 'A central de notificações'),
                ),
                _MenuItem(
                  icon: Icons.settings_outlined,
                  iconColor: AppColors.onSurfaceVariant,
                  title: 'Configurações da conta',
                  subtitle: 'Segurança, senha e privacidade',
                  onTap: () => profile.isGuest
                      ? context.push(Routes.login)
                      : _openSettings(context, ref, profile),
                ),
                _MenuItem(
                  icon: Icons.support_agent,
                  title: 'Ajuda & Suporte local',
                  subtitle: 'Fale direto com o time FeiraOn',
                  trailing: const Pill(
                    label: 'Online',
                    dot: true,
                    background: Colors.transparent,
                    foreground: AppColors.primaryContainer,
                    padding: EdgeInsets.zero,
                  ),
                  onTap: () => showComingSoon(context, 'O suporte'),
                ),
              ],
            ),
          ),
          if (profile.isAdmin) ...[
            const SizedBox(height: 12),
            Padding(
              padding: AppSpacing.horizontal,
              child: _MenuItem(
                icon: Icons.cloud_upload_outlined,
                title: 'Popular dados de demonstração',
                subtitle: 'Grava lojas, produtos e ofertas do protótipo',
                trailing: const Pill(
                  label: 'Admin',
                  padding: EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                ),
                onTap: () => _seed(context, ref),
              ),
            ),
          ],
          const SizedBox(height: 20),
          const Padding(padding: AppSpacing.horizontal, child: _CityBanner()),
          const SizedBox(height: 12),
          Center(
            child: TextButton.icon(
              style: TextButton.styleFrom(foregroundColor: AppColors.error),
              icon: const Icon(Icons.logout, size: 18),
              label: Text(
                profile.isGuest ? 'Entrar na conta' : 'Sair da Conta',
                style: AppText.labelMd,
              ),
              onPressed: () => profile.isGuest
                  ? context.push(Routes.login)
                  : _signOut(context, ref),
            ),
          ),
        ],
      ),
    );
  }

  /// Telas que exigem conta: visitante vai para o login antes.
  void _openOrLogin(BuildContext context, ProfileData profile, String route) {
    if (profile.isGuest) {
      context.push(
        Uri(path: Routes.login, queryParameters: {'from': route}).toString(),
      );
    } else {
      context.push(route);
    }
  }

  Future<void> _openSettings(
    BuildContext context,
    WidgetRef ref,
    ProfileData profile,
  ) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.person_outline),
              title: const Text('Editar dados pessoais'),
              onTap: () => Navigator.pop(sheetContext, 'edit'),
            ),
            ListTile(
              leading: const Icon(Icons.lock_reset),
              title: const Text('Trocar senha'),
              subtitle: Text('Enviamos um link para ${profile.email}'),
              onTap: () => Navigator.pop(sheetContext, 'password'),
            ),
          ],
        ),
      ),
    );
    if (!context.mounted) return;
    switch (action) {
      case 'edit':
        context.push(Routes.profileEdit);
      case 'password':
        final message = await ref
            .read(profileActionsProvider)
            .sendPasswordReset(profile.email);
        if (context.mounted) showAppSnack(context, message);
    }
  }

  Future<void> _seed(BuildContext context, WidgetRef ref) async {
    showAppSnack(context, 'Gravando dados de demonstração...');
    final message = await ref.read(profileActionsProvider).seedDemoData();
    if (context.mounted) showAppSnack(context, message);
  }

  Future<void> _signOut(BuildContext context, WidgetRef ref) async {
    await ref.read(profileActionsProvider).signOut();
    if (context.mounted) showAppSnack(context, 'Você saiu da sua conta.');
  }
}

class _GreenHeader extends StatelessWidget {
  const _GreenHeader();

  @override
  Widget build(BuildContext context) {
    const radius = Radius.circular(AppSpacing.radiusXl);
    return Container(
      height: 152,
      width: double.infinity,
      decoration: const BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.vertical(bottom: radius),
        boxShadow: AppShadows.md,
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(bottom: radius),
        child: Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: _SkylinePainter(
                  color: Colors.white.withValues(alpha: 0.08),
                  fill: true,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.margin,
                20,
                AppSpacing.margin,
                0,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          'Feira de Santana é da gente!',
                          style: AppText.headlineMd.copyWith(
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Icon(
                        Icons.favorite,
                        size: 20,
                        color: AppColors.tertiaryFixed,
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Conectando você às melhores lojas e produtores do comércio '
                    'local feirense.',
                    style: AppText.bodySm.copyWith(
                      color: AppColors.primaryFixedDim,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _UserCard extends StatelessWidget {
  const _UserCard({required this.profile});

  final ProfileData profile;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      radius: AppSpacing.radiusLg,
      shadow: AppShadows.md,
      child: Row(
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                padding: const EdgeInsets.all(4),
                decoration: const BoxDecoration(
                  color: AppColors.surfaceContainerHigh,
                  shape: BoxShape.circle,
                ),
                child: NetImage(
                  url: profile.photoUrl,
                  width: 64,
                  height: 64,
                  radius: 32,
                  icon: Icons.person,
                ),
              ),
              Positioned(
                right: -2,
                bottom: -2,
                child: Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: AppColors.primaryContainer,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                  child: const Icon(
                    Icons.verified_outlined,
                    size: 14,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  profile.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.headlineSm,
                ),
                Text(
                  profile.email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.bodySm.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                if (profile.isGuest) ...[
                  const SizedBox(height: 6),
                  const Pill(
                    label: 'Perfil de demonstração',
                    background: AppColors.tertiaryFixed,
                    foreground: AppColors.onTertiaryFixed,
                  ),
                ],
              ],
            ),
          ),
          IconButton(
            tooltip: 'Editar dados pessoais',
            icon: const Icon(Icons.edit_outlined, size: 18),
            color: AppColors.textSecondary,
            onPressed: () => profile.isGuest
                ? context.push(Routes.login)
                : context.push(Routes.profileEdit),
          ),
        ],
      ),
    );
  }
}

class _Stats extends StatelessWidget {
  const _Stats({required this.profile});

  final ProfileData profile;

  @override
  Widget build(BuildContext context) {
    final stats = profile.isGuest
        ? const [
            ('12', 'Compras no Mês', AppColors.primary),
            ('R\$ 148', 'Economizados', AppColors.primary),
            ('5', 'Bairros Apoiados', AppColors.tertiary),
          ]
        : [
            ('${profile.ordersCount}', 'Compras', AppColors.primary),
            ('${profile.ordersInProgress}', 'Em andamento', AppColors.primary),
            (
              '${profile.neighborhoodsCount}',
              'Bairros Apoiados',
              AppColors.tertiary,
            ),
          ];
    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      ),
      child: Row(
        children: [
          for (var i = 0; i < stats.length; i++) ...[
            if (i > 0) const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: AppCard(
                radius: AppSpacing.radiusSm,
                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                child: Column(
                  children: [
                    Text(
                      stats[i].$1,
                      style: AppText.headlineSm.copyWith(color: stats[i].$3),
                    ),
                    Text(
                      stats[i].$2,
                      textAlign: TextAlign.center,
                      style: AppText.labelSm.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _MenuItem extends StatelessWidget {
  const _MenuItem({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.iconColor = AppColors.primary,
    this.trailing,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final Widget? trailing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AppCard(
        padding: const EdgeInsets.all(14),
        onTap: onTap,
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.surfaceContainer,
                borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              ),
              child: Icon(icon, color: iconColor, size: 22),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppText.labelLg),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.bodySm.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: AppSpacing.sm),
              trailing!,
            ],
            const SizedBox(width: 4),
            const Icon(
              Icons.chevron_right,
              color: AppColors.textSecondary,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}

class _CityBanner extends StatelessWidget {
  const _CityBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.secondary,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        boxShadow: AppShadows.md,
      ),
      child: Stack(
        children: [
          Positioned(
            right: -32,
            bottom: -32,
            child: Container(
              width: 160,
              height: 160,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.tertiaryContainer.withValues(alpha: 0.3),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: AppColors.tertiaryFixed,
                        borderRadius: BorderRadius.circular(
                          AppSpacing.radiusSm,
                        ),
                      ),
                      child: const Icon(
                        Icons.storefront,
                        size: 18,
                        color: AppColors.onTertiaryFixed,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        'COMÉRCIO DE BAIRRO',
                        style: AppText.labelSm.copyWith(
                          color: AppColors.secondaryFixed,
                        ),
                      ),
                    ),
                    Text(
                      '#CompreEmFeira',
                      style: AppText.labelSm.copyWith(
                        color: AppColors.tertiaryFixed,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  'Cada compra transforma nossa cidade.',
                  style: AppText.headlineSm.copyWith(color: Colors.white),
                ),
                const SizedBox(height: 4),
                Text(
                  'Ao comprar pelo FeiraOn você gera empregos e fortalece os '
                  'comerciantes de Feira de Santana.',
                  style: AppText.bodySm.copyWith(
                    color: AppColors.secondaryFixed,
                  ),
                ),
                const SizedBox(height: 12),
                const SizedBox(
                  height: 56,
                  width: double.infinity,
                  child: CustomPaint(
                    painter: _SkylinePainter(color: AppColors.tertiaryFixedDim),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'FeiraOn • Orgulho de Ser Feirense',
                        style: AppText.labelSm.copyWith(
                          color: AppColors.surfaceContainerHighest,
                        ),
                      ),
                    ),
                    PillButton(
                      label: 'Conhecer Lojas',
                      expand: false,
                      height: 32,
                      background: AppColors.tertiaryFixed,
                      foreground: AppColors.onTertiaryFixed,
                      style: AppText.labelSm,
                      onPressed: () => context.go(Routes.stores),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Skyline estilizado de Feira de Santana (casarios, igreja e torre).
class _SkylinePainter extends CustomPainter {
  const _SkylinePainter({required this.color, this.fill = false});

  final Color color;
  final bool fill;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final base = h - 2;
    double x(double f) => w * f;

    final path = Path()
      ..moveTo(0, base)
      ..lineTo(x(0.05), base)
      // casinha
      ..lineTo(x(0.05), base - h * 0.3)
      ..lineTo(x(0.08), base - h * 0.3)
      ..lineTo(x(0.08), base)
      ..lineTo(x(0.14), base)
      // igreja (torre com cúpula)
      ..lineTo(x(0.15), base - h * 0.55)
      ..quadraticBezierTo(x(0.18), base - h * 0.85, x(0.21), base - h * 0.55)
      ..lineTo(x(0.22), base)
      ..lineTo(x(0.28), base)
      // casario com telhado
      ..lineTo(x(0.29), base - h * 0.55)
      ..lineTo(x(0.33), base - h * 0.85)
      ..lineTo(x(0.37), base - h * 0.55)
      ..lineTo(x(0.37), base)
      ..lineTo(x(0.44), base)
      // antena
      ..lineTo(x(0.45), base - h * 0.3)
      ..lineTo(x(0.46), base)
      ..lineTo(x(0.52), base)
      // catedral (maior)
      ..lineTo(x(0.53), base - h * 0.6)
      ..lineTo(x(0.58), base - h * 0.95)
      ..lineTo(x(0.63), base - h * 0.6)
      ..lineTo(x(0.64), base)
      ..lineTo(x(0.7), base)
      // prédio baixo
      ..lineTo(x(0.7), base - h * 0.35)
      ..lineTo(x(0.75), base - h * 0.35)
      ..lineTo(x(0.75), base)
      ..lineTo(x(0.82), base)
      // coreto
      ..lineTo(x(0.85), base - h * 0.5)
      ..lineTo(x(0.88), base)
      ..lineTo(w, base);

    if (fill) path.lineTo(w, h);
    if (fill) path.lineTo(0, h);

    final paint = Paint()
      ..color = color
      ..strokeWidth = 2
      ..strokeJoin = StrokeJoin.round
      ..style = fill ? PaintingStyle.fill : PaintingStyle.stroke;
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_SkylinePainter old) =>
      old.color != color || old.fill != fill;
}
