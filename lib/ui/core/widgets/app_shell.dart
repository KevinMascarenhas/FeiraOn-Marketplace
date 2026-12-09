import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../chat/view_models/chat_view_models.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import 'wide_screen_frame.dart';

/// Estrutura com a barra de navegação inferior do protótipo:
/// Início, Categorias, Lojas, Chat e Perfil. Favoritos e Pedidos ficam
/// dentro do Perfil (rotas filhas da aba). A aba Chat mostra o total de
/// mensagens não lidas.
///
/// No computador ([WideScreenFrame.isWide]) as mesmas abas viram um menu
/// lateral, e o conteúdo ganha a largura toda.
class AppShell extends ConsumerWidget {
  const AppShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  static const _items = [
    (Icons.home_outlined, Icons.home, 'Início'),
    (Icons.grid_view, Icons.grid_view_rounded, 'Categorias'),
    (Icons.storefront_outlined, Icons.storefront, 'Lojas'),
    (Icons.chat_bubble_outline, Icons.chat_bubble, 'Chat'),
    (Icons.person_outline, Icons.person, 'Perfil'),
  ];

  /// Posição da aba Chat em [_items] (mesma ordem das branches do router).
  static const _chatIndex = 3;

  void _goTo(int index) => navigationShell.goBranch(
    index,
    initialLocation: index == navigationShell.currentIndex,
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unreadChats = ref.watch(unreadChatsProvider);
    int badgeFor(int index) => index == _chatIndex ? unreadChats : 0;

    if (WideScreenFrame.isWide(context)) {
      return Scaffold(
        body: Row(
          children: [
            NavigationRail(
              extended: true,
              minExtendedWidth: 200,
              backgroundColor: AppColors.surface,
              indicatorColor: AppColors.secondaryContainer,
              selectedIndex: navigationShell.currentIndex,
              onDestinationSelected: _goTo,
              selectedIconTheme: const IconThemeData(
                color: AppColors.primaryContainer,
              ),
              unselectedIconTheme: const IconThemeData(
                color: AppColors.onSurfaceVariant,
              ),
              selectedLabelTextStyle: AppText.labelMd.copyWith(
                color: AppColors.primaryContainer,
                fontWeight: FontWeight.w700,
              ),
              unselectedLabelTextStyle: AppText.labelMd.copyWith(
                color: AppColors.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
              destinations: [
                for (var i = 0; i < _items.length; i++)
                  NavigationRailDestination(
                    icon: _CountBadge(
                      count: badgeFor(i),
                      child: Icon(_items[i].$1),
                    ),
                    selectedIcon: _CountBadge(
                      count: badgeFor(i),
                      child: Icon(_items[i].$2),
                    ),
                    label: Text(_items[i].$3),
                  ),
              ],
            ),
            const VerticalDivider(
              width: 1,
              thickness: 1,
              color: AppColors.borderSubtle,
            ),
            Expanded(child: navigationShell),
          ],
        ),
      );
    }

    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.surface.withValues(alpha: 0.97),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0D000000),
              blurRadius: 12,
              offset: Offset(0, -2),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 64,
            child: Row(
              children: [
                for (var i = 0; i < _items.length; i++)
                  Expanded(
                    child: _NavItem(
                      icon: _items[i].$1,
                      selectedIcon: _items[i].$2,
                      label: _items[i].$3,
                      badge: badgeFor(i),
                      selected: i == navigationShell.currentIndex,
                      onTap: () => _goTo(i),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.badge = 0,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;

  /// Selo com o número de não lidas (0 = sem selo).
  final int badge;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected
        ? AppColors.primaryContainer
        : AppColors.onSurfaceVariant;
    return Semantics(
      selected: selected,
      button: true,
      label: badge > 0 ? '$label, $badge não lidas' : label,
      child: InkResponse(
        onTap: onTap,
        radius: 32,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _CountBadge(
              count: badge,
              child: Icon(selected ? selectedIcon : icon, size: 24, color: color),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.labelSm.copyWith(
                color: color,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Ícone com o selo vermelho de não lidas (some quando [count] é 0).
class _CountBadge extends StatelessWidget {
  const _CountBadge({required this.count, required this.child});

  final int count;
  final Widget child;

  @override
  Widget build(BuildContext context) => Badge(
    isLabelVisible: count > 0,
    backgroundColor: AppColors.flagRed,
    label: Text(count > 99 ? '99+' : '$count'),
    child: child,
  );
}
