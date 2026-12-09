import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../data/providers.dart';
import '../../../domain/models/listings.dart';
import '../../../routing/routes.dart';
import '../../cart/view_models/cart_view_model.dart';
import '../../notifications/view_models/notifications_view_model.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';
import 'feira_stripes.dart';
import 'feiraon_logo.dart';
import 'net_image.dart';

// =====================================================================
// Componentes reutilizados pelas telas do protótipo (design system).
// =====================================================================

/// Barra superior padrão: logo + título, notificações e avatar, sobre fundo
/// branco e com as faixas vermelha e verde da bandeira de Feira na base.
/// Com [showBack], mostra a seta de voltar antes do logo.
class AppTopBar extends StatelessWidget implements PreferredSizeWidget {
  const AppTopBar({
    required this.title,
    this.eyebrow,
    this.showBack = false,
    this.showNotifications,
    this.avatarUrl,
    this.showCart = true,
    super.key,
  });

  final String title;

  /// Texto pequeno acima do título (ex.: "FEIRA DE SANTANA - BA").
  final String? eyebrow;
  final bool showBack;
  final bool? showNotifications;
  final String? avatarUrl;

  /// Atalho do carrinho (escondido na própria tela do carrinho).
  final bool showCart;

  @override
  Size get preferredSize => const Size.fromHeight(64 + FeiraStripes.height);

  @override
  Widget build(BuildContext context) {
    final notifications = showNotifications ?? !showBack;
    return Material(
      color: AppColors.flagWhite,
      elevation: 0,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: Color(0x0A000000),
              blurRadius: 8,
              offset: Offset(0, 1),
            ),
          ],
        ),
        child: SafeArea(
          bottom: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                height: 64,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.margin,
                  ),
                  child: Row(
                    children: [
                      if (showBack) ...[
                        Transform.translate(
                          offset: const Offset(-8, 0),
                          child: IconButton(
                            tooltip: 'Voltar',
                            icon: const Icon(Icons.arrow_back),
                            onPressed: () => goBack(context),
                          ),
                        ),
                      ],
                      FeiraOnLogo(
                        height: showBack ? 26 : 30,
                        showSlogan: !showBack,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (eyebrow != null)
                              Text(
                                eyebrow!.toUpperCase(),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppText.labelSm.copyWith(
                                  color: AppColors.primary,
                                ),
                              ),
                            Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.headlineSm,
                            ),
                          ],
                        ),
                      ),
                      if (showCart) const _CartAction(),
                      if (notifications) const _NotificationsAction(),
                      // Foto do usuário logado (ícone padrão para visitantes).
                      Consumer(
                        builder: (context, ref, _) => UserAvatar(
                          url: avatarUrl ?? ref.watch(currentUserPhotoProvider),
                          onTap: () => context.go(Routes.profile),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const FeiraStripes(),
            ],
          ),
        ),
      ),
    );
  }
}

/// Atalho para o carrinho; só aparece quando há itens nele.
class _CartAction extends ConsumerWidget {
  const _CartAction();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(
      cartViewModelProvider.select((cart) => cart.totalItems),
    );
    if (count == 0) return const SizedBox.shrink();
    return IconButton(
      tooltip: 'Carrinho',
      color: AppColors.onSurfaceVariant,
      onPressed: () => context.push(Routes.cart),
      icon: Badge(
        label: Text('$count'),
        child: const Icon(Icons.shopping_bag_outlined),
      ),
    );
  }
}

/// Sino da barra superior, com o número de avisos não lidos.
class _NotificationsAction extends ConsumerWidget {
  const _NotificationsAction();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unread = ref.watch(unreadNotificationsProvider);
    return IconButton(
      tooltip: 'Notificações',
      color: AppColors.onSurfaceVariant,
      onPressed: () => context.push(Routes.notifications),
      icon: Badge(
        isLabelVisible: unread > 0,
        backgroundColor: AppColors.flagRed,
        label: Text(unread > 9 ? '9+' : '$unread'),
        child: Icon(
          unread > 0 ? Icons.notifications : Icons.notifications_outlined,
        ),
      ),
    );
  }
}

/// Volta para a tela anterior; sem histórico, vai para a Home.
void goBack(BuildContext context) {
  if (context.canPop()) {
    context.pop();
  } else {
    context.go(Routes.home);
  }
}

/// Avatar redondo com anel verde (canto superior direito).
class UserAvatar extends StatelessWidget {
  const UserAvatar({this.url, this.size = 32, this.onTap, super.key});

  final String? url;
  final double size;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: size + 4,
        height: size + 4,
        margin: const EdgeInsets.only(left: AppSpacing.xs),
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.primary.withValues(alpha: 0.2),
        ),
        child: NetImage(
          url: url,
          width: size,
          height: size,
          radius: size,
          icon: Icons.person,
        ),
      ),
    );
  }
}

/// Card branco com cantos arredondados e sombra discreta.
class AppCard extends StatelessWidget {
  const AppCard({
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.md),
    this.radius = AppSpacing.radiusMd,
    this.color = AppColors.surfaceCard,
    this.onTap,
    this.shadow = AppShadows.sm,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color color;
  final VoidCallback? onTap;
  final List<BoxShadow> shadow;

  @override
  Widget build(BuildContext context) {
    final shape = BorderRadius.circular(radius);
    return DecoratedBox(
      decoration: BoxDecoration(borderRadius: shape, boxShadow: shadow),
      child: Material(
        color: color,
        borderRadius: shape,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// Selo arredondado (status, frete, desconto...).
class Pill extends StatelessWidget {
  const Pill({
    required this.label,
    this.icon,
    this.background = AppColors.secondaryContainer,
    this.foreground = AppColors.onSecondaryContainer,
    this.dot = false,
    this.padding = const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    this.style,
    this.radius = 999,
    super.key,
  });

  final String label;
  final IconData? icon;
  final Color background;
  final Color foreground;

  /// Bolinha à esquerda (ex.: "• Aberto agora").
  final bool dot;
  final EdgeInsetsGeometry padding;
  final TextStyle? style;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(radius),
      ),
      // Text.rich (e não Row + Flexible) para funcionar tanto com largura
      // limitada (corta com "...") quanto ilimitada (dentro de Row/Stack).
      child: Text.rich(
        TextSpan(
          children: [
            if (dot)
              WidgetSpan(
                alignment: PlaceholderAlignment.middle,
                child: Container(
                  width: 6,
                  height: 6,
                  margin: const EdgeInsets.only(right: 4),
                  decoration: const BoxDecoration(
                    color: AppColors.primaryContainer,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            if (icon != null)
              WidgetSpan(
                alignment: PlaceholderAlignment.middle,
                child: Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: Icon(icon, size: 14, color: foreground),
                ),
              ),
            TextSpan(text: label),
          ],
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: (style ?? AppText.labelSm).copyWith(color: foreground),
      ),
    );
  }
}

/// Selo vermelho de desconto (ex.: "-15%").
class DiscountBadge extends StatelessWidget {
  const DiscountBadge({required this.label, super.key});

  final String label;

  @override
  Widget build(BuildContext context) => Pill(
    label: label,
    background: AppColors.statusAlert,
    foreground: Colors.white,
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
  );
}

/// Título de seção com ícone opcional e link "Ver mais".
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    required this.title,
    this.icon,
    this.iconColor = AppColors.primary,
    this.actionLabel,
    this.onAction,
    this.trailing,
    this.subtitle,
    this.padding = AppSpacing.horizontal,
    super.key,
  });

  final String title;
  final IconData? icon;
  final Color iconColor;
  final String? actionLabel;
  final VoidCallback? onAction;

  /// Texto à direita quando não há ação (ex.: "5 seções").
  final Widget? trailing;
  final String? subtitle;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, size: 20, color: iconColor),
            const SizedBox(width: AppSpacing.xs),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppText.headlineSm),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    style: AppText.bodySm.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
          if (actionLabel != null)
            InkWell(
              onTap: onAction,
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      actionLabel!,
                      style: AppText.labelMd.copyWith(color: AppColors.primary),
                    ),
                    const Icon(
                      Icons.chevron_right,
                      size: 16,
                      color: AppColors.primary,
                    ),
                  ],
                ),
              ),
            )
          else
            ?trailing,
        ],
      ),
    );
  }
}

/// Campo de busca arredondado com lupa.
///
/// Com [onTap] o campo vira um atalho (somente leitura) para a tela de busca.
class SearchBox extends StatelessWidget {
  const SearchBox({
    required this.hint,
    this.controller,
    this.onChanged,
    this.onSubmitted,
    this.onTap,
    this.onClear,
    this.trailing,
    this.autofocus = false,
    this.fillColor = AppColors.surfacePage,
    this.height = 48,
    this.shadow = const [],
    super.key,
  });

  final String hint;
  final TextEditingController? controller;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onTap;

  /// Mostra o botão "x" quando informado.
  final VoidCallback? onClear;
  final Widget? trailing;
  final bool autofocus;
  final Color fillColor;
  final double height;
  final List<BoxShadow> shadow;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: fillColor,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        boxShadow: shadow,
      ),
      child: Row(
        children: [
          const SizedBox(width: 14),
          const Icon(Icons.search, color: AppColors.textSecondary, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: controller,
              readOnly: onTap != null,
              onTap: onTap,
              onChanged: onChanged,
              onSubmitted: onSubmitted,
              autofocus: autofocus,
              textInputAction: TextInputAction.search,
              style: AppText.bodyMd.copyWith(color: AppColors.onSurface),
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: AppText.bodyMd.copyWith(
                  color: AppColors.textSecondary,
                ),
                isDense: true,
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
          if (onClear != null)
            IconButton(
              tooltip: 'Limpar busca',
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.close, size: 18),
              color: AppColors.onSurfaceVariant,
              onPressed: onClear,
            ),
          if (trailing != null) ...[trailing!, const SizedBox(width: 10)],
          if (onClear == null && trailing == null) const SizedBox(width: 14),
        ],
      ),
    );
  }
}

/// Chip de filtro (selecionado = verde).
class FilterChipButton extends StatelessWidget {
  const FilterChipButton({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
    this.trailingIcon,
    this.count,
    this.unselectedColor = AppColors.surfaceCard,
    this.shadow = AppShadows.sm,
    super.key,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;
  final IconData? trailingIcon;

  /// Contador ao lado do texto (ex.: tabs de pedidos).
  final int? count;
  final Color unselectedColor;
  final List<BoxShadow> shadow;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? Colors.white : AppColors.onSurfaceVariant;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        boxShadow: selected || unselectedColor == AppColors.surfaceCard
            ? shadow
            : const [],
      ),
      child: Material(
        color: selected ? AppColors.primaryContainer : unselectedColor,
        borderRadius: BorderRadius.circular(999),
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(
                    icon,
                    size: 16,
                    color: selected ? Colors.white : AppColors.primary,
                  ),
                  const SizedBox(width: 6),
                ],
                Text(label, style: AppText.labelMd.copyWith(color: fg)),
                if (count != null) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: selected
                          ? Colors.white.withValues(alpha: 0.2)
                          : AppColors.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '$count',
                      style: AppText.labelSm.copyWith(
                        color: selected ? Colors.white : AppColors.onSurface,
                      ),
                    ),
                  ),
                ],
                if (trailingIcon != null) ...[
                  const SizedBox(width: 4),
                  Icon(trailingIcon, size: 16, color: fg),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Lista horizontal rolável com margem lateral padrão.
class HorizontalList extends StatelessWidget {
  const HorizontalList({
    required this.children,
    this.spacing = AppSpacing.sm,
    this.height,
    this.padding = const EdgeInsets.symmetric(
      horizontal: AppSpacing.margin,
      vertical: 4,
    ),
    super.key,
  });

  final List<Widget> children;
  final double spacing;
  final double? height;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final row = SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: padding,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) SizedBox(width: spacing),
            children[i],
          ],
        ],
      ),
    );
    return height == null ? row : SizedBox(height: height, child: row);
  }
}

/// Estrela + nota (+ quantidade de avaliações).
/// Com `count: 0` mostra [emptyLabel] ("Sem avaliações" por padrão; para
/// produtos use [RatingLabel.noProductReviews]).
class RatingLabel extends StatelessWidget {
  const RatingLabel({
    required this.rating,
    this.count,
    this.countSuffix = '',
    this.emptyLabel = 'Sem avaliações',
    this.starColor = AppColors.tertiaryFixedDim,
    this.style,
    super.key,
  });

  final double rating;
  final int? count;

  /// Ex.: " avaliações" → "(124 avaliações)".
  final String countSuffix;

  /// Texto quando ainda não há nenhuma avaliação.
  final String emptyLabel;
  final Color starColor;
  final TextStyle? style;

  static const noProductReviews = 'Esse produto ainda não possui avaliações';

  @override
  Widget build(BuildContext context) {
    final base = style ?? AppText.labelSm.copyWith(color: AppColors.onSurface);
    // Loja/produto ainda sem nenhuma avaliação: nada de nota "0.0".
    // Text.rich quebra a linha quando o espaço é curto (cards estreitos).
    if (count == 0) {
      return Text.rich(
        TextSpan(
          children: [
            WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: Icon(
                Icons.star_outline_rounded,
                size: 15,
                color: starColor,
              ),
            ),
            TextSpan(text: ' $emptyLabel'),
          ],
        ),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: base.copyWith(
          color: AppColors.textSecondary,
          fontWeight: FontWeight.w400,
        ),
      );
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.star_rounded, size: 15, color: starColor),
        const SizedBox(width: 2),
        Text(
          rating.toStringAsFixed(1),
          style: base.copyWith(fontWeight: FontWeight.w700),
        ),
        if (count != null) ...[
          const SizedBox(width: 3),
          Text(
            '($count$countSuffix)',
            style: base.copyWith(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w400,
            ),
          ),
        ],
      ],
    );
  }
}

/// Botão redondo de favorito (coração).
class FavoriteButton extends StatelessWidget {
  const FavoriteButton({
    required this.isFavorite,
    required this.onPressed,
    this.size = 32,
    this.background = const Color(0xE6FFFFFF),
    this.inactiveColor = AppColors.textSecondary,
    this.shadow = AppShadows.sm,
    super.key,
  });

  final bool isFavorite;
  final VoidCallback onPressed;
  final double size;
  final Color background;
  final Color inactiveColor;
  final List<BoxShadow> shadow;

  @override
  Widget build(BuildContext context) {
    return CircleIconButton(
      icon: isFavorite ? Icons.favorite : Icons.favorite_border,
      color: isFavorite ? AppColors.statusAlert : inactiveColor,
      background: background,
      size: size,
      shadow: shadow,
      tooltip: isFavorite ? 'Remover dos favoritos' : 'Favoritar',
      onPressed: onPressed,
    );
  }
}

/// Botão circular com ícone (compartilhar, favoritar, rotas...).
class CircleIconButton extends StatelessWidget {
  const CircleIconButton({
    required this.icon,
    required this.onPressed,
    this.color = AppColors.onSurface,
    this.background = AppColors.surfaceContainer,
    this.size = 40,
    this.shadow = const [],
    this.tooltip,
    super.key,
  });

  final IconData icon;
  final VoidCallback onPressed;
  final Color color;
  final Color background;
  final double size;
  final List<BoxShadow> shadow;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final button = DecoratedBox(
      decoration: BoxDecoration(shape: BoxShape.circle, boxShadow: shadow),
      child: Material(
        color: background,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: SizedBox(
            width: size,
            height: size,
            child: Icon(icon, color: color, size: size * 0.55),
          ),
        ),
      ),
    );
    return tooltip == null ? button : Tooltip(message: tooltip, child: button);
  }
}

/// Botão em pílula (CTA principal ou tonal).
class PillButton extends StatelessWidget {
  const PillButton({
    required this.label,
    required this.onPressed,
    this.icon,
    this.background = AppColors.primaryContainer,
    this.foreground = Colors.white,
    this.height = 44,
    this.radius = 999,
    this.style,
    this.shadow = AppShadows.sm,
    this.expand = true,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Color background;
  final Color foreground;
  final double height;
  final double radius;
  final TextStyle? style;
  final List<BoxShadow> shadow;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final shape = BorderRadius.circular(radius);
    final text = Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: (style ?? AppText.labelMd).copyWith(color: foreground),
    );
    return DecoratedBox(
      decoration: BoxDecoration(borderRadius: shape, boxShadow: shadow),
      child: Material(
        color: background,
        borderRadius: shape,
        child: InkWell(
          borderRadius: shape,
          onTap: onPressed,
          child: SizedBox(
            height: height,
            width: expand ? double.infinity : null,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 18, color: foreground),
                    const SizedBox(width: 6),
                  ],
                  // Flexible só quando a largura é limitada (expand):
                  // dentro de uma Row a largura chega ilimitada.
                  if (expand) Flexible(child: text) else text,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Avatar quadrado com as iniciais da loja (ex.: "EC").
class InitialsAvatar extends StatelessWidget {
  const InitialsAvatar({
    required this.initials,
    this.size = 48,
    this.background = AppColors.secondaryContainer,
    this.foreground = AppColors.primary,
    super.key,
  });

  final String initials;
  final double size;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      ),
      child: Text(
        initials,
        style: AppText.headlineSm.copyWith(
          color: foreground,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// Cores (texto, fundo) de cada [NoteTone].
({Color fg, Color bg}) toneColors(NoteTone tone) => switch (tone) {
  NoteTone.primary => (
    fg: AppColors.primary,
    bg: AppColors.surfaceContainerLow,
  ),
  NoteTone.secondary => (
    fg: AppColors.secondary,
    bg: AppColors.surfaceContainerLow,
  ),
  NoteTone.neutral => (
    fg: AppColors.onSurfaceVariant,
    bg: AppColors.surfaceContainerLow,
  ),
  NoteTone.highlight => (
    fg: AppColors.onSecondaryContainer,
    bg: const Color(0x66BAEBCA),
  ),
};

/// Mensagem rápida no rodapé (substitui os "toasts" do protótipo).
void showAppSnack(
  BuildContext context,
  String message, {
  String? actionLabel,
  VoidCallback? onAction,
}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 3),
        action: actionLabel == null
            ? null
            : SnackBarAction(label: actionLabel, onPressed: onAction ?? () {}),
      ),
    );
}
