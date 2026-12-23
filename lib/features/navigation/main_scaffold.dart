import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/auth/auth_provider.dart';
import '../../core/auth/auth_state.dart';
import '../../core/config/app_features.dart';
import '../../core/constants/app_enums.dart';
import '../../core/providers/chat_provider.dart';
import '../../core/providers/catalog_provider.dart';
import '../../core/providers/logistics_provider.dart';
import '../../core/providers/orders_provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/jota_pressable.dart';
import '../catalog/presentation/home_catalog_refresh.dart';
import '../lives/application/lives_providers.dart';
import '../../core/utils/status_labels.dart';

class _Tab {
  const _Tab(
    this.path,
    this.icon,
    this.activeIcon,
    this.label, {
    this.badge = 0,
  });
  final String path;
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final int badge;
}

/// Navegación inferior según el modo activo: comprador, tienda, encargado,
/// repartidor (moto: su turno y envíos asignados; estándar: rutas) u
/// operador de depósito.
class MainScaffold extends ConsumerStatefulWidget {
  final Widget child;

  const MainScaffold({super.key, required this.child});

  @override
  ConsumerState<MainScaffold> createState() => _MainScaffoldState();
}

class _MainScaffoldState extends ConsumerState<MainScaffold> {
  static const _exitWindow = Duration(seconds: 2);
  Timer? _exitTimer;

  void _resetExitTimer() {
    _exitTimer?.cancel();
    _exitTimer = null;
  }

  void _onBack(String homePath, int currentIndex) {
    if (currentIndex != 0) {
      context.go(homePath);
      return;
    }

    if (_exitTimer != null) {
      _resetExitTimer();
      unawaited(SystemNavigator.pop());
      return;
    }

    _exitTimer = Timer(_exitWindow, _resetExitTimer);
    ScaffoldMessenger.of(context)
      ..removeCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Presiona atrás otra vez para salir'),
          duration: _exitWindow,
        ),
      );
  }

  @override
  void dispose() {
    _resetExitTimer();
    super.dispose();
  }

  List<_Tab> _tabsFor(AppRole role, int unreadChats, int riderTasks, {bool standardRider = false}) {
    return switch (role) {
      // v4: el repartidor estándar trabaja por rutas (recojo y entrega);
      // 05-11-2026: a la moto se le asignan solos los prioritarios en turno.
      AppRole.delivery when standardRider => [
          const _Tab('/rider/runs', Icons.route_outlined, Icons.route, 'Rutas'),
          const _Tab('/rider/earnings', Icons.payments_outlined, Icons.payments, 'Ganancias'),
          const _Tab('/profile', Icons.person_outline, Icons.person, 'Mi perfil'),
        ],
      AppRole.warehouseOperator => [
          const _Tab('/warehouse', Icons.warehouse_outlined, Icons.warehouse, 'Depósito'),
          const _Tab('/profile', Icons.person_outline, Icons.person, 'Mi perfil'),
        ],
      AppRole.seller => [
          const _Tab('/home', Icons.dashboard_outlined, Icons.dashboard, 'Inicio'),
          _Tab('/chat', Icons.chat_bubble_outline, Icons.chat_bubble, 'Chats', badge: unreadChats),
          if (AppFeatures.paymentsEnabled)
            const _Tab('/sales', Icons.bar_chart_outlined, Icons.bar_chart, 'Mis ventas')
          else
            const _Tab('/store/products', Icons.inventory_2_outlined, Icons.inventory_2, 'Productos'),
          const _Tab('/store', Icons.storefront_outlined, Icons.storefront, 'Mi tienda'),
          const _Tab('/profile', Icons.person_outline, Icons.person, 'Mi perfil'),
        ],
      AppRole.storeManager => [
          _Tab('/chat', Icons.forum_outlined, Icons.forum, 'Bandeja', badge: unreadChats),
          const _Tab('/sales', Icons.inventory_2_outlined, Icons.inventory_2, 'Pedidos'),
          const _Tab('/manager/performance', Icons.insights_outlined, Icons.insights, 'Desempeño'),
          const _Tab('/profile', Icons.person_outline, Icons.person, 'Mi perfil'),
        ],
      AppRole.delivery => [
          const _Tab('/rider', Icons.schedule_outlined, Icons.schedule, 'Mi turno'),
          _Tab('/rider/shipments', Icons.local_shipping_outlined, Icons.local_shipping, 'Mis envíos', badge: riderTasks),
          const _Tab('/rider/earnings', Icons.payments_outlined, Icons.payments, 'Ganancias'),
          const _Tab('/profile', Icons.person_outline, Icons.person, 'Mi perfil'),
        ],
      _ => [
          const _Tab('/home', Icons.home_outlined, Icons.home, 'Inicio'),
          _Tab('/chat', Icons.chat_bubble_outline, Icons.chat_bubble, 'Chats', badge: unreadChats),
          if (AppFeatures.livesEnabled)
            const _Tab('/lives', Icons.live_tv_outlined, Icons.live_tv, 'Lives'),
          const _Tab('/saved', Icons.bookmark_border, Icons.bookmark, 'Guardados'),
          const _Tab('/profile', Icons.person_outline, Icons.person, 'Mi perfil'),
        ],
    };
  }

  /// Pestaña de la ruta actual, o -1 si la ruta no es de ninguna pestaña
  /// de este modo (p. ej. quedó `/rider/shipments` al entrar como
  /// repartidor estándar).
  int _selectedIndex(BuildContext context, List<_Tab> tabs) {
    final location = GoRouterState.of(context).uri.path;
    var best = -1;
    var bestLength = -1;
    for (var i = 0; i < tabs.length; i++) {
      final p = tabs[i].path;
      if (p == '/lives') continue;
      if ((location == p || location.startsWith('$p/')) &&
          p.length > bestLength) {
        best = i;
        bestLength = p.length;
      }
    }
    return best;
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AuthState>(authProvider, (previous, next) {
      if (previous is AuthAuthenticated &&
          next is AuthAuthenticated &&
          previous.activeRole != next.activeRole) {
        _resetExitTimer();
        context.go(next.activeRole.home);
      }
    });

    final authState = ref.watch(authProvider);
    final deliveryEnabled = ref.watch(AppFeatures.deliveryEnabled);
    final role = authState is AuthAuthenticated &&
            (deliveryEnabled || !isDeliveryRoute(authState.activeRole.home))
        ? authState.activeRole
        : AppRole.buyer;
    final unreadChats = ref.watch(unreadChatsProvider);
    final rider = deliveryEnabled ? ref.watch(currentRiderProvider) : null;
    final riderTasks = role == AppRole.delivery && rider != null
        ? ref
              .watch(riderShipmentsProvider)
              .where((s) => riderHasTask(s, rider.id))
              .length
        : 0;
    // Visitante sin cuenta: mira la portada y entra cuando quiera comprar o vender.
    final tabs = authState is AuthAuthenticated
        ? _tabsFor(
            role,
            unreadChats,
            riderTasks,
            standardRider: rider?.isStandard ?? false,
          )
        : const [
            _Tab('/home', Icons.home_outlined, Icons.home, 'Inicio'),
            // Los lives son públicos: el invitado también entra con la J.
            if (AppFeatures.livesEnabled)
              _Tab('/lives', Icons.live_tv_outlined, Icons.live_tv, 'Lives'),
            _Tab('/auth/login', Icons.login_outlined, Icons.login, 'Ingresar'),
          ];
    final currentIndex = _selectedIndex(context, tabs);
    if (currentIndex != 0 || ModalRoute.isCurrentOf(context) == false) {
      _resetExitTimer();
    }

    Widget icon(IconData data, int badge) => Badge(
      isLabelVisible: badge > 0,
      label: Text(badge > 9 ? '9+' : '$badge'),
      child: Icon(data),
    );

    final livesIndex = tabs.indexWhere((tab) => tab.path == '/lives');
    void openLives() {
      FocusManager.instance.primaryFocus?.unfocus();
      HapticFeedback.lightImpact();
      ref.invalidate(livesFeedProvider);
      context.push('/lives');
    }

    final scaffold = Scaffold(
      body: widget.child,
      floatingActionButtonLocation: const _LivesButtonLocation(),
      floatingActionButton: livesIndex < 0
          ? null
          : _LivesButton(onTap: openLives),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.border, width: 1)),
        ),
        child: BottomNavigationBar(
          currentIndex: currentIndex >= 0 && currentIndex < tabs.length
              ? currentIndex
              : 0,
          onTap: (idx) {
            if (idx == livesIndex) {
              openLives();
              return;
            }
            final path = tabs[idx].path;
            if (idx == currentIndex &&
                GoRouterState.of(context).uri.path == path) {
              if (path == '/home') {
                ref.read(homeReselectProvider.notifier).state++;
              }
              return;
            }
            FocusManager.instance.primaryFocus?.unfocus();
            if (path == '/home') {
              ref.read(homeScrollProvider).offset = 0;
              refreshHomeCatalog(ref);
            }
            context.go(path);
          },
          items: [
            for (final (index, tab) in tabs.indexed)
              if (index == livesIndex)
                BottomNavigationBarItem(
                  icon: const SizedBox.square(dimension: 24),
                  label: tab.label,
                )
              else
                BottomNavigationBarItem(
                  icon: icon(tab.icon, tab.badge),
                  activeIcon: icon(tab.activeIcon, tab.badge),
                  label: tab.label,
                ),
          ],
          selectedItemColor: AppColors.primary,
          unselectedItemColor: AppColors.textTertiary,
          selectedLabelStyle: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 11,
          ),
          unselectedLabelStyle: const TextStyle(
            fontWeight: FontWeight.w500,
            fontSize: 11,
          ),
          showUnselectedLabels: true,
          type: BottomNavigationBarType.fixed,
          backgroundColor: AppColors.surface,
          elevation: 0,
        ),
      ),
    );

    // go_router consulta primero el navegador interno. Si el shell está
    // apilado sobre otra pantalla, su ruta también debe poder desapilarse.
    return PopScope<Object?>(
      canPop: ModalRoute.isFirstOf(context) == false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _onBack(tabs.first.path, currentIndex);
      },
      child: scaffold,
    );
  }
}

class _LivesButtonLocation extends FloatingActionButtonLocation {
  const _LivesButtonLocation();

  // Scaffold keeps the whole circle tappable across the body and bar boundary.
  @override
  Offset getOffset(ScaffoldPrelayoutGeometry geometry) => Offset(
    (geometry.scaffoldSize.width - geometry.floatingActionButtonSize.width) / 2,
    geometry.contentBottom - 17,
  );
}

class _LivesButton extends ConsumerWidget {
  const _LivesButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context).textTheme;
    final hasLive =
        ref.watch(livesFeedProvider).value?.any((live) => live.status == 'LIVE') ??
        false;
    return JotaPressable(
      semanticLabel: 'Lives',
      onTap: onTap,
      child: ExcludeSemantics(
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Material(
              color: AppColors.primary,
              shadowColor: AppColors.shadow,
              elevation: 3,
              shape: const CircleBorder(),
              child: SizedBox.square(
                dimension: 52,
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      'J',
                      style: theme.displayMedium?.copyWith(
                        color: AppColors.textInverse,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (hasLive)
              const Positioned(
                top: 0,
                right: 0,
                child: Badge(
                  backgroundColor: AppColors.error,
                  smallSize: AppSpacing.sm,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
