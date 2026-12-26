import 'dart:async';

import '../../features/lives/presentation/widgets/live_discovery_widgets.dart';
import '../../features/lives/presentation/seller/live_schedule_screen.dart';
import '../network/dto/live_programming.dart';
import '../../features/lives/presentation/seller/live_earnings_screen.dart';
import '../config/app_features.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../auth/auth_provider.dart';
import '../auth/auth_state.dart';
import '../constants/app_enums.dart';
import '../providers/admin_provider.dart';
import '../utils/status_labels.dart';

import '../../features/splash/splash_screen.dart';
import '../../features/navigation/main_scaffold.dart';
import '../../features/catalog/presentation/screens/home_catalog_screen.dart';
import '../../features/chat/chat_screen.dart';
import '../../features/chat/conversation_screen.dart';
import '../../features/account/account_screen.dart';

import '../../features/offers_ranking/presentation/screens/my_offers_screen.dart';
import '../../features/offers_ranking/presentation/screens/create_offer_screen.dart';

// Catalog Screens
import '../../features/catalog/presentation/screens/my_products_screen.dart';
import '../../features/videos/application/shared_video_service.dart';
import '../../features/videos/presentation/my_videos_screen.dart';
import '../../features/videos/presentation/video_author_profile_screen.dart';
import '../../features/videos/presentation/video_player_screen.dart';
import 'video_links.dart';
import '../../features/catalog/presentation/screens/bank_details_screen.dart';
import '../../features/catalog/presentation/screens/store_profile_screen.dart';
import '../../features/catalog/presentation/screens/store_map_screen.dart';
import '../../features/catalog/presentation/screens/store_wall_screen.dart';
import '../../features/catalog/presentation/screens/store_followers_screen.dart';
import '../../features/catalog/presentation/screens/store_payment_qr_screen.dart';
import '../../features/catalog/presentation/screens/category_management_screen.dart';
import '../../features/catalog/presentation/screens/public_store_profile_screen.dart';
import '../../features/catalog/presentation/screens/product_detail_screen.dart';

import '../../features/lives/presentation/screens/live_coins_screen.dart';
import '../../features/lives/presentation/screens/live_feed_screen.dart';
import '../../features/lives/presentation/seller/my_lives_screen.dart';
import '../../features/lives/presentation/seller/live_form_screen.dart';
import '../../features/lives/presentation/seller/live_catalog_screen.dart';
import '../../features/lives/presentation/seller/live_prepare_screen.dart';
import '../../features/lives/presentation/seller/live_host_screen.dart';
import '../../features/lives/presentation/seller/live_summary_screen.dart';

// Cart & Checkout
import '../../features/cart_checkout/presentation/screens/my_purchases_screen.dart';
import '../../features/cart_checkout/presentation/screens/my_sales_screen.dart';
import '../../features/cart_checkout/presentation/screens/checkout_screen.dart';
import '../../features/cart_checkout/presentation/screens/payment_screen.dart';
import '../../features/cart_checkout/presentation/screens/order_success_screen.dart';
import '../../features/cart_checkout/presentation/screens/order_detail_screen.dart';
import '../../features/cart_checkout/presentation/screens/pending_handoff_screen.dart';
import '../../features/saved/presentation/screens/saved_screen.dart';

// Logística v2 (repartidor), encargados, destacados y direcciones
import '../../features/logistics/presentation/screens/rider_home_screen.dart';
import '../../features/logistics/presentation/screens/rider_shipments_screen.dart';
import '../../features/logistics/presentation/screens/rider_shipment_detail_screen.dart';
import '../../features/store_staff/staff_screen.dart';
import '../../features/store_staff/my_performance_screen.dart';
import '../../features/featured/featured_screen.dart';
import '../../features/account/addresses_screen.dart';
import '../../features/account/account_data_screen.dart';
import '../../features/account/change_password_screen.dart';
import '../../features/account/change_contact_screen.dart';
import '../../features/cart_checkout/presentation/screens/report_payment_screen.dart';

// Reviews
import '../../features/reviews/presentation/screens/leave_review_screen.dart';
import '../../features/reviews/presentation/screens/my_reviews_screen.dart';

// Notifications
import '../../features/notifications/presentation/screens/notification_history_screen.dart';

// Admin
import '../../features/admin/presentation/screens/admin_dashboard_screen.dart';
import '../../features/admin/presentation/screens/admin_daily_users_screen.dart';
import '../../features/admin/presentation/screens/admin_videos_screen.dart';
import '../../features/admin/presentation/screens/lives/admin_broadcasts_screen.dart';
import '../../features/admin/presentation/screens/lives/admin_coins_screen.dart';
import '../../features/admin/presentation/screens/lives/admin_gift_payouts_screen.dart';
import '../../features/admin/presentation/screens/lives/admin_gifts_screen.dart';
import '../../features/admin/presentation/screens/lives/admin_lives_hub_screen.dart';


// Auth Screens
import '../../features/auth/presentation/screens/register_screen.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/two_fa_verification_screen.dart';
import '../../features/auth/presentation/screens/forgot_password_screen.dart';
import '../../features/auth/presentation/screens/reset_password_screen.dart';
import '../../features/auth/presentation/screens/enable_two_fa_screen.dart';
import '../../features/auth/presentation/screens/seller_courier_signup_screen.dart';
import '../../features/auth/presentation/screens/privacy_screen.dart';

// Subscription Screens
import '../../features/subscriptions/presentation/screens/seller_plans_screen.dart';
import '../../features/logistics/presentation/screens/tracking_screen.dart';
import '../../features/logistics/presentation/screens/package_label_screen.dart';
import '../../features/logistics/presentation/screens/scan_screen.dart';
import '../../features/logistics/presentation/screens/rider_runs_screen.dart';
import '../../features/logistics/presentation/screens/rider_earnings_screen.dart';
import '../../features/warehouse/warehouse_screen.dart';
import '../../features/identity/identity_screen.dart';
import '../../features/admin/presentation/screens/admin_shifts_screen.dart';
import '../../features/admin/presentation/screens/admin_shipments_screen.dart';
import '../../features/admin/presentation/screens/admin_logistics_v4_screens.dart';
import '../../features/admin/presentation/screens/admin_identity_v4_screens.dart';
import '../../features/admin/presentation/screens/admin_subscriptions_screen.dart';
import '../../features/admin/presentation/screens/admin_orders_screen.dart';
import '../constants/enum_codec.dart';
import '../providers/logistics_provider.dart' show currentRiderProvider;
import '../../features/subscriptions/presentation/screens/my_subscription_screen.dart';
import '../v4/store_paused_widgets.dart';
import '../v4/v4_providers.dart' show mySubscriptionProvider;
import '../../features/featured/featured_credits_screen.dart';

// Support Screens
import '../../features/support/presentation/screens/report_issue_screen.dart';
import '../../features/support/presentation/screens/support_hub_screen.dart';
import '../../features/support/presentation/screens/my_tickets_screen.dart';
import '../../features/support/presentation/screens/admin_tickets_screen.dart';
import '../../features/support/presentation/screens/admin_ticket_detail_screen.dart';
import '../../features/support/presentation/screens/support_dashboard_screen.dart';
import '../../features/cart_checkout/presentation/screens/my_payments_screen.dart';
import '../../features/cart_checkout/presentation/screens/store_earnings_screen.dart';


/// Rutas que se pueden ver sin sesión.
/// Lo que se puede ver sin cuenta: la portada, los productos y las tiendas
/// (además del login/registro). Lo demás pide iniciar sesión.
bool _isPublicLocation(String location) =>
    location == '/splash' ||
    location == '/home' ||
    location == '/lives' ||
    location.startsWith('/lives/') ||
    location.startsWith('/product/') ||
    location.startsWith('/store-profile/') ||
    location == '/stores' ||
    location == '/stores/map' ||
    location.startsWith('/p/') ||
    location.startsWith('/t/') ||
    location.startsWith('/l/') ||
    location.startsWith('/v/') ||
    location.startsWith('/u/') ||
    location.startsWith('/videos/') ||
    (location.startsWith('/auth') && location != '/auth/kyc') ||
    location == '/reset-password';

/// `?from=` del login: a dónde volver después de entrar (solo rutas internas).
/// Las pantallas propias de un rol (repartidor, depósito, admin, tienda,
/// encargado) no se reabren: si otra cuenta entra después de cerrar sesión
/// ahí, iría a la pantalla del usuario anterior.
String? _returnTo(GoRouterState state) {
  final from = state.uri.queryParameters['from'];
  if (from == null || !from.startsWith('/') || from == '/splash') return null;
  if (from.startsWith('/auth') && Uri.tryParse(from)?.path != '/auth/kyc') return null;
  const roleScreens = ['/rider', '/warehouse', '/admin', '/support/admin', '/sales', '/store', '/manager'];
  if (roleScreens.any((p) => from == p || from.startsWith('$p/') || from.startsWith('$p?'))) return null;
  return from;
}

/// Tabs del bottom nav: sin transición (se cambian 100+ veces al día,
/// skill jota-motion §1).
Page<void> _tab(GoRouterState state, Widget child) =>
    NoTransitionPage<void>(key: state.pageKey, child: child);

class _RouterRefresh extends ChangeNotifier {
  void refresh() => notifyListeners();
}

String _roleHome(Ref ref, AppRole role) {
  final home = deliveryRedirect(
    role.home,
    deliveryEnabled: ref.read(AppFeatures.deliveryEnabled),
  ) ?? role.home;
  if (home == '/rider' && (ref.read(currentRiderProvider)?.isStandard ?? false)) {
    return '/rider/runs';
  }
  return home;
}

class AppBackButtonDispatcher extends RootBackButtonDispatcher {
  AppBackButtonDispatcher(this.router, this.roleHome);

  final GoRouter router;
  final String? Function() roleHome;

  @override
  Future<bool> didPopRoute() async {
    if (await super.didPopRoute()) return true;
    final path = router.routerDelegate.currentConfiguration.uri.path;
    if (path == '/home' || _isStartingRoute(path) || path == roleHome()) {
      return false;
    }
    router.go('/home');
    return true;
  }
}

final appBackButtonDispatcherProvider = Provider<AppBackButtonDispatcher>((ref) {
  return AppBackButtonDispatcher(ref.watch(routerProvider), () {
    final auth = ref.read(authProvider);
    return auth is AuthAuthenticated ? _roleHome(ref, auth.activeRole) : null;
  });
});

bool _isStartingRoute(String path) =>
    path == '/splash' || path == '/auth/2fa-verification';

Uri? _shortContentLinkDestination(Uri uri) {
  final segments = uri.pathSegments;
  if (segments.length != 2 || segments.last.isEmpty) return null;
  final id = Uri.encodeComponent(segments.last);
  final path = switch (segments.first) {
    'p' => '/product/$id',
    't' => '/store-profile/$id',
    'l' => '/lives/$id',
    'v' || 'u' => videoDeepLinkLocation(uri),
    _ => null,
  };
  if (path == null) return null;
  return Uri.parse(path).replace(
    query: uri.hasQuery ? uri.query : null,
    fragment: uri.hasFragment ? uri.fragment : null,
  );
}

class _ContentLinkObserver with WidgetsBindingObserver {
  _ContentLinkObserver(this.router);

  final GoRouter router;
  static const _prefixes = [
    '/p/',
    '/t/',
    '/l/',
    '/v/',
    '/u/',
    '/product/',
    '/store-profile/',
    '/lives/',
    '/videos/',
  ];

  bool _isLiveRoom(String path) =>
      path.startsWith('/lives/') && path != '/lives/coins';

  @override
  Future<bool> didPushRouteInformation(RouteInformation routeInformation) async {
    final uri = routeInformation.uri;
    if (!_prefixes.any(uri.path.startsWith) ||
        router.routerDelegate.currentConfiguration.isEmpty) {
      return false;
    }

    // La configuración base conserva su URI cuando hay una pantalla apilada.
    final current = router.state.uri;
    if (_isStartingRoute(current.path)) return false;
    final target = _shortContentLinkDestination(uri) ?? uri;
    if (current.path == target.path &&
        current.query == target.query &&
        current.fragment == target.fragment) {
      return true;
    }

    // Deja que go_router reemplace el feed al abrir otra sala en directo.
    if (_isLiveRoom(target.path) &&
        (current.path == '/lives' || _isLiveRoom(current.path))) {
      return false;
    }

    unawaited(router.push<void>(uri.toString()));
    return true;
  }
}

/// Router de la app. Escucha [authProvider] para redirigir:
/// sin sesión se navega la portada, productos y tiendas; lo demás → login
/// (y de vuelta a donde estaba); con sesión en login/registro → su inicio.
final routerProvider = Provider<GoRouter>((ref) {
  // Claves por instancia: al reiniciar la app (AppRestart) el router nuevo
  // no hereda el Navigator del anterior.
  final rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');
  final shellNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'shell');
  final authListenable = ValueNotifier<AuthState>(ref.read(authProvider));
  // Al cerrar sesión se vuelve a la portada (no al login).
  var loggedOut = false;
  ref.listen<AuthState>(authProvider, (prev, next) {
    if (prev is AuthAuthenticated && next is AuthUnauthenticated) loggedOut = true;
    authListenable.value = next;
  });
  final refresh = _RouterRefresh();
  authListenable.addListener(refresh.refresh);
  ref.listen(AppFeatures.sellerIdentityRequired, (_, _) => refresh.refresh());
  ref.listen(AppFeatures.deliveryEnabled, (_, _) => refresh.refresh());
  ref.onDispose(() {
    authListenable.dispose();
    refresh.dispose();
  });

  final router = GoRouter(
    navigatorKey: rootNavigatorKey,
    observers: [UnfocusOnPushObserver()],
    initialLocation: '/splash',
    refreshListenable: refresh,
    redirect: (context, state) {
      final auth = authListenable.value;
      final location = state.matchedLocation;
      final deliveryEnabled = ref.read(AppFeatures.deliveryEnabled);
      final blocked = sellerIdentityRedirect(state.uri,
              requiredForSeller: ref.read(AppFeatures.sellerIdentityRequired)) ??
          featureRedirect(state.uri.path) ??
          deliveryRedirect(state.uri.path, deliveryEnabled: deliveryEnabled);
      if (blocked != null) return blocked;
      if (state.uri.path == '/') return '/home';
      String roleHome(AppRole role) => _roleHome(ref, role);
      if (auth is AuthUnauthenticated && loggedOut) {
        loggedOut = false;
        return '/home';
      }
      // Sin sesión se navega la portada; lo personal pide entrar y después
      // vuelve a donde estaba (`?from=`).
      if ((auth is AuthUnauthenticated || auth is AuthError) && !_isPublicLocation(location)) {
        final from = location == '/identity/didit-return' ? location : state.uri.toString();
        return '/auth/login?from=${Uri.encodeComponent(from)}';
      }
      if (auth is AuthUnauthenticated && location == '/auth/2fa-verification') {
        return '/auth/login';
      }
      if (auth is AuthTwoFactorRequired && location != '/auth/2fa-verification') {
        return '/auth/2fa-verification';
      }
      if (auth is AuthAuthenticated &&
          (location == '/auth/login' ||
              location == '/auth/register' ||
              location == '/auth/2fa-verification')) {
        // Registro con `ci`: la cuenta ya es vendedora → onboarding de tienda.
        final newSeller = location == '/auth/register' &&
            auth.activeRole == AppRole.seller &&
            auth.kycStatus == KycStatus.unverified;
        if (newSeller) return '/store/profile';
        return _returnTo(state) ?? roleHome(auth.activeRole);
      }
      // Cada modo tiene su inicio: el repartidor no ve la portada de compras.
      if (auth is AuthAuthenticated && location == '/home' && roleHome(auth.activeRole) != '/' && auth.activeRole != AppRole.buyer && auth.activeRole != AppRole.seller) {
        return roleHome(auth.activeRole);
      }
      if ((location == '/store/followers' ||
              location == '/store/lives' ||
              location.startsWith('/store/lives/')) &&
          auth is AuthAuthenticated &&
          (!auth.isSeller || auth.activeRole != AppRole.seller)) {
        return roleHome(auth.activeRole);
      }
      // Herramientas internas: solo ADMIN (o modo pruebas activo).
      final internal = location.startsWith('/admin') ||
          location.startsWith('/support/admin') ||
          location.startsWith('/store/categories');
      if (internal && auth is AuthAuthenticated && !auth.isAdmin && !ref.read(testToolsEnabledProvider)) {
        return '/home';
      }
      // Panel del repartidor: rol DELIVERY (o modo pruebas).
      if (location.startsWith('/rider') && auth is AuthAuthenticated && !auth.isDelivery && !ref.read(testToolsEnabledProvider)) {
        return '/home';
      }
      // v4: el repartidor estándar trabaja por rutas (el inicio de la moto es su turno).
      if ((location == '/rider' || location == '/rider/shipments') && auth is AuthAuthenticated && (ref.read(currentRiderProvider)?.isStandard ?? false)) {
        return '/rider/runs';
      }
      // Depósito: operador o admin (o modo pruebas).
      if (location.startsWith('/warehouse') &&
          auth is AuthAuthenticated &&
          !auth.isWarehouseOperator &&
          !auth.isAdmin &&
          !ref.read(testToolsEnabledProvider)) {
        return '/home';
      }
      // Desempeño del encargado: rol STORE_MANAGER (o modo pruebas).
      if (location.startsWith('/manager') && auth is AuthAuthenticated && !auth.isStoreManager && !ref.read(testToolsEnabledProvider)) {
        return '/home';
      }
      return null;
    },
    routes: [
      GoRoute(path: '/', redirect: (_, _) => '/home'),
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),
      // Auth Routes
      GoRoute(
        path: '/auth/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/auth/register',
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: '/auth/2fa-verification',
        builder: (context, state) => const TwoFaVerificationScreen(),
      ),
      GoRoute(
        path: '/auth/forgot-password',
        builder: (context, state) => ForgotPasswordScreen(email: state.uri.queryParameters['email']),
      ),
      GoRoute(
        path: '/auth/reset-password',
        builder: (context, state) => ResetPasswordScreen(
          token: state.uri.queryParameters['token'],
          email: state.uri.queryParameters['email'],
        ),
      ),
      // Enlaces para compartir (App Links / Universal Links cuando el back
      // configure el dominio): /p/:id → producto, /t/:id → tienda, /l/:id → live.
      GoRoute(
        path: '/l/:liveId',
        redirect: (_, state) => _shortContentLinkDestination(state.uri)?.toString(),
      ),
      GoRoute(
        path: '/v/:id',
        redirect: (_, state) => _shortContentLinkDestination(state.uri)?.toString() ?? '/home',
      ),
      GoRoute(
        path: '/u/:userId',
        redirect: (_, state) =>
            _shortContentLinkDestination(state.uri)?.toString() ?? '/home',
      ),
      GoRoute(
        path: '/videos/author/:userId',
        parentNavigatorKey: rootNavigatorKey,
        builder: (_, state) => VideoAuthorProfileScreen(
          userId: state.pathParameters['userId']!,
        ),
      ),
      GoRoute(
        path: '/videos/:id',
        parentNavigatorKey: rootNavigatorKey,
        builder: (_, state) {
          final id = state.pathParameters['id']!;
          final extra = state.extra;
          return VideoPlayerScreen(
            key: ValueKey(id),
            id: id,
            playlist: extra is StoreVideoPlaylist ? extra : null,
          );
        },
      ),
      GoRoute(
        path: '/p/:productId',
        redirect: (_, state) => _shortContentLinkDestination(state.uri)?.toString(),
      ),
      GoRoute(
        path: '/t/:sellerId',
        redirect: (_, state) => _shortContentLinkDestination(state.uri)?.toString(),
      ),
      // Enlace del correo de recuperación: FRONTEND_URL/reset-password?token=…
      GoRoute(
        path: '/reset-password',
        redirect: (context, state) => '/auth/reset-password?${state.uri.query}',
      ),
      GoRoute(
        path: '/auth/enable-2fa',
        builder: (context, state) => const EnableTwoFaScreen(),
      ),
      GoRoute(
        path: '/identity/didit-return',
        redirect: (_, _) => '/auth/kyc?diditReturn=true',
      ),
      GoRoute(
        path: '/auth/kyc',
        builder: (context, state) => ValueListenableBuilder<AuthState>(
          valueListenable: authListenable,
          builder: (context, auth, _) {
            if (auth is! AuthAuthenticated) {
              return const Scaffold(body: Center(child: CircularProgressIndicator()));
            }
            return IdentityScreen(
              diditReturn: state.uri.queryParameters['diditReturn'] == 'true',
            );
          },
        ),
      ),
      GoRoute(
        path: '/identity',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => IdentityScreen(
          purpose: enumFromApi(IdentityPurpose.values, state.uri.queryParameters['purpose'], IdentityPurpose.seller),
        ),
      ),
      GoRoute(
        path: '/tracking/:id',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => TrackingScreen(shipmentId: state.pathParameters['id'] ?? ''),
      ),
      GoRoute(
        path: '/orders/:id/label',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => PackageLabelScreen(orderId: state.pathParameters['id'] ?? ''),
      ),
      GoRoute(
        path: '/scan',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => ScanScreen(warehouseId: state.uri.queryParameters['warehouseId']),
      ),
      GoRoute(
        path: '/rider/runs/:id',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => RunDetailScreen(runId: state.pathParameters['id'] ?? ''),
      ),
      GoRoute(
        path: '/admin/videos',
        parentNavigatorKey: rootNavigatorKey,
        builder: (_, _) => const AdminVideosScreen(),
      ),
      GoRoute(
        path: '/admin/lives',
        parentNavigatorKey: rootNavigatorKey,
        builder: (_, _) => const AdminLivesHubScreen(),
        routes: [
          GoRoute(path: 'broadcasts', builder: (_, _) => const AdminBroadcastsScreen()),
          GoRoute(path: 'gifts', builder: (_, _) => const AdminGiftsScreen()),
          GoRoute(path: 'coins', builder: (_, _) => const AdminCoinsScreen()),
          GoRoute(path: 'gift-payouts', builder: (_, _) => const AdminGiftPayoutsScreen()),
        ],
      ),
      // Admin v4: logística, identidad y planes.
      GoRoute(path: '/admin/zones', parentNavigatorKey: rootNavigatorKey, builder: (context, state) => const AdminZonesScreen()),
      GoRoute(path: '/admin/warehouses', parentNavigatorKey: rootNavigatorKey, builder: (context, state) => const AdminWarehousesScreen()),
      GoRoute(
        path: '/admin/runs',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => AdminRunsScreen(initialStatus: state.uri.queryParameters['status']),
      ),
      GoRoute(
        path: '/admin/runs/:id',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => AdminRunDetailScreen(runId: state.pathParameters['id'] ?? ''),
      ),
      GoRoute(path: '/admin/live-map', parentNavigatorKey: rootNavigatorKey, builder: (context, state) => const AdminLiveMapScreen()),
      GoRoute(path: '/admin/identity', parentNavigatorKey: rootNavigatorKey, builder: (context, state) => const AdminIdentityScreen()),
      // 05-11-2026: turnos de reparto (ya no hay solicitudes de repartidor).
      GoRoute(path: '/admin/shifts', parentNavigatorKey: rootNavigatorKey, builder: (context, state) => const AdminShiftsScreen()),
      // 05-11 noche: avisos «Prioritario sin moto / sin movimiento».
      GoRoute(
        path: '/admin/shipments',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => AdminShipmentsScreen(
          status: state.uri.queryParameters['status'],
          deliveryType: state.uri.queryParameters['deliveryType'],
        ),
      ),
      GoRoute(
        path: '/admin/shifts/:id',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => AdminShiftDetailScreen(shiftId: state.pathParameters['id'] ?? ''),
      ),
      GoRoute(path: '/admin/plans', parentNavigatorKey: rootNavigatorKey, builder: (context, state) => const AdminSubscriptionsScreen()),
      // Buscador de órdenes (`GET /admin/orders`).
      GoRoute(path: '/admin/orders', parentNavigatorKey: rootNavigatorKey, builder: (context, state) => const AdminOrdersScreen()),
      GoRoute(
        path: '/auth/seller-courier-signup',
        builder: (context, state) => const SellerCourierSignupScreen(),
      ),
      GoRoute(
        path: '/auth/privacy',
        builder: (context, state) => const PrivacyScreen(),
      ),
      // Subscription Routes (root-level so they push over the bottom nav)
      GoRoute(
        path: '/subscriptions/plans',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const SellerPlansScreen(),
      ),
      GoRoute(
        path: '/subscriptions/mine',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const MySubscriptionScreen(),
        onExit: (_, _) {
          if (ref.mounted) ref.invalidate(mySubscriptionProvider);
          return true;
        },
      ),
      GoRoute(path: '/subscriptions/qr-payment', redirect: (context, state) => '/subscriptions/mine'),
      // Support Routes
      GoRoute(
        path: '/support/report',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) {
          final extra = state.extra;
          return ReportIssueScreen(
            orderId: extra is String ? extra : (extra is ReportTarget ? extra.orderId : null),
            reviewId: extra is ReportTarget ? extra.reviewId : null,
            // «Otro problema» (GENERAL): `/support/report?kind=general`.
            general: state.uri.queryParameters['kind'] == 'general',
          );
        },
      ),
      // «Ayuda y reclamos»: pedido, reseña, otro problema y mis reclamos.
      GoRoute(
        path: '/support',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const SupportHubScreen(),
      ),
      GoRoute(
        path: '/support/mine',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const MyTicketsScreen(),
      ),
      GoRoute(
        path: '/support/admin/dashboard',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const SupportDashboardScreen(),
      ),
      GoRoute(
        path: '/support/admin/tickets',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const AdminTicketsScreen(),
      ),
      GoRoute(
        path: '/support/admin/ticket-detail/:id',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => AdminTicketDetailScreen(ticketId: state.pathParameters['id'] ?? ''),
      ),
      // Catálogo y compra (flujo principal)
      GoRoute(
        path: '/product/:id',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => ProductDetailScreen(
          productId: state.pathParameters['id'] ?? '',
          heroPrefix: state.extra as String? ?? 'catalog',
        ),
      ),
      // F3: lives y tiendas
      GoRoute(path: '/store/lives/schedules', builder: (_, _) => const MyLiveSchedulesScreen()),
      GoRoute(path: '/store/lives/schedules/new', builder: (_, state) => LiveScheduleFormScreen(title: state.extra as String?)),
      GoRoute(path: '/store/lives/schedules/edit', builder: (_, state) => state.extra is LiveScheduleDto
          ? LiveScheduleFormScreen(schedule: state.extra as LiveScheduleDto)
          : const MyLiveSchedulesScreen()),
      GoRoute(path: '/account/following', builder: (_, _) => const FollowingStoresScreen()),
      GoRoute(path: '/lives', builder: (_, _) => const LiveFeedScreen()),
      GoRoute(path: '/lives/coins', builder: (_, _) => const LiveCoinsScreen()),
      GoRoute(
        path: '/lives/:id',
        builder: (_, state) => LiveFeedScreen(initialId: state.pathParameters['id']),
      ),
      // F2: entrega coordinada
      GoRoute(
        path: '/chat/:handoffChatId',
        redirect: (_, state) => '/chat/conversation/${state.pathParameters['handoffChatId']}',
      ),
      GoRoute(
        path: '/pending-handoff',
        parentNavigatorKey: rootNavigatorKey,
        builder: (_, state) => PendingHandoffScreen(initialRole: state.uri.queryParameters['role']),
      ),
      GoRoute(path: '/cart', redirect: (_, _) => '/home'),
      GoRoute(path: '/cart/checkout', redirect: (_, _) => '/home'),
      GoRoute(
        path: '/checkout',
        parentNavigatorKey: rootNavigatorKey,
        redirect: (_, state) => switch (state.extra) {
          BuyNowRequest(:final liveId) when liveId != null && liveId.isNotEmpty => null,
          BuyNowRequest(:final product) => '/product/${Uri.encodeComponent(product.id)}',
          _ => '/home',
        },
        builder: (context, state) => CheckoutScreen(buyNow: state.extra as BuyNowRequest),
      ),
      GoRoute(
        path: '/checkout/payment',
        parentNavigatorKey: rootNavigatorKey,
        // Reabrir un pago: `extra: PaymentArgs` o `?intent=<paymentIntentId>`
        // (desde Mis compras o una notificación).
        builder: (context, state) => PaymentScreen(
          args: state.extra is PaymentArgs
              ? state.extra as PaymentArgs
              : state.uri.queryParameters['intent'] == null
                  ? null
                  : PaymentArgs(intentId: state.uri.queryParameters['intent']!),
        ),
      ),
      GoRoute(
        path: '/checkout/success',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => OrderSuccessScreen(
          intentId: state.extra as String? ?? '',
          returnToLive: state.uri.queryParameters['returnToLive'] == '1',
        ),
      ),
      GoRoute(
        path: '/payments/report',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const ReportPaymentScreen(),
      ),
      GoRoute(path: '/account/data', parentNavigatorKey: rootNavigatorKey, builder: (context, state) => const AccountDataScreen()),
      GoRoute(path: '/account/password', parentNavigatorKey: rootNavigatorKey, builder: (context, state) => const ChangePasswordScreen()),
      // Cambiar celular. El correo no se puede cambiar.
      GoRoute(
        path: '/account/contact',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const ChangeContactScreen(),
      ),
      GoRoute(
        path: '/account/addresses',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => AddressesScreen(
          selectMode: state.uri.queryParameters['select'] == '1',
          selectedId: state.uri.queryParameters['selected'],
        ),
      ),
      GoRoute(
        path: '/orders/:id',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) {
          final viewer = switch (state.uri.queryParameters['as']) {
            'store' || 'seller' || 'manager' => OrderViewer.store,
            'rider' => OrderViewer.rider,
            'admin' => OrderViewer.admin,
            _ => OrderViewer.buyer,
          };
          return OrderDetailScreen(orderId: state.pathParameters['id'] ?? '', viewer: viewer);
        },
      ),
      GoRoute(
        path: '/rider/shipment/:id',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => RiderShipmentDetailScreen(shipmentId: state.pathParameters['id'] ?? ''),
      ),
      // Tienda del vendedor
      GoRoute(
        path: '/store/lives',
        parentNavigatorKey: rootNavigatorKey,
        builder: (_, _) => const MyLivesScreen(),
        routes: [
          GoRoute(
            path: 'earnings',
            builder: (_, _) => const StorePausedGate(
              title: 'Ingresos de lives',
              explanation: 'Activa tu plan para consultar los ingresos de tus lives.',
              child: LiveEarningsScreen(),
            ),
          ),
          GoRoute(path: 'new', builder: (_, _) => const LiveFormScreen()),
          GoRoute(path: ':id/catalog', builder: (_, s) => LiveCatalogScreen(id: s.pathParameters['id']!)),
          GoRoute(path: ':id/prepare', builder: (_, s) => LivePrepareScreen(id: s.pathParameters['id']!)),
          GoRoute(path: ':id/host', builder: (_, s) => LiveHostScreen(id: s.pathParameters['id']!)),
          GoRoute(path: ':id/summary', builder: (_, s) => LiveSummaryScreen(id: s.pathParameters['id']!)),
        ],
      ),
      if (AppFeatures.paymentsEnabled)
        GoRoute(path: '/store/products', parentNavigatorKey: rootNavigatorKey, builder: (context, state) => const MyProductsScreen()),
      GoRoute(path: '/store/payments', parentNavigatorKey: rootNavigatorKey, builder: (context, state) => const MyPaymentsScreen()),
      // Ingresos y ganancia (`GET /stores/me/earnings`, solo el dueño).
      GoRoute(
        path: '/store/earnings',
        parentNavigatorKey: rootNavigatorKey,
        builder: (_, _) => const StorePausedGate(
          title: 'Ingresos',
          explanation: 'Activa tu plan para consultar las estadísticas y los ingresos de tu tienda.',
          child: StoreEarningsScreen(),
        ),
      ),
      GoRoute(path: '/store/staff', parentNavigatorKey: rootNavigatorKey, builder: (context, state) => const StaffScreen()),
      GoRoute(
        path: '/store/featured',
        parentNavigatorKey: rootNavigatorKey,
        builder: (_, _) => const StorePausedGate(
          title: 'Destacados',
          explanation: 'Activa tu plan para gestionar tus destacados.',
          child: FeaturedScreen(),
        ),
      ),
      GoRoute(
        path: '/store/featured-credits',
        parentNavigatorKey: rootNavigatorKey,
        builder: (_, _) => const StorePausedGate(
          title: 'Destacados de premio',
          explanation: 'Activa tu plan para usar tus créditos para destacados.',
          child: FeaturedCreditsScreen(),
        ),
      ),
      GoRoute(path: '/store/bank-details', parentNavigatorKey: rootNavigatorKey, builder: (context, state) => const BankDetailsScreen()),
      GoRoute(
        path: StorePaymentQrScreen.route,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const StorePaymentQrScreen(),
      ),
      GoRoute(
        path: '/store/videos',
        parentNavigatorKey: rootNavigatorKey,
        builder: (_, state) => MyVideosScreen(
          sharedVideo: state.extra is SharedVideo ? state.extra as SharedVideo : null,
          openUpload: state.uri.queryParameters['upload'] == '1',
        ),
      ),
      GoRoute(path: '/store/followers', parentNavigatorKey: rootNavigatorKey, builder: (_, _) => const StoreFollowersScreen()),
      GoRoute(path: '/store/profile', parentNavigatorKey: rootNavigatorKey, builder: (context, state) => const StoreProfileScreen()),
      GoRoute(
        path: '/stores',
        parentNavigatorKey: rootNavigatorKey,
        builder: (_, state) {
          final city = state.uri.queryParameters['city']?.trim();
          final department = enumFromApiOrNull(
            BolivianDepartment.values,
            state.uri.queryParameters['department'],
          );
          return StoreWallScreen(
            key: ValueKey((city, department)),
            filter: city == null || city.isEmpty ? null : (city: city, department: department),
          );
        },
      ),
      GoRoute(
        path: '/stores/map',
        parentNavigatorKey: rootNavigatorKey,
        builder: (_, _) => const StoreMapScreen(),
      ),
      GoRoute(path: '/store/categories', parentNavigatorKey: rootNavigatorKey, builder: (context, state) => const CategoryManagementScreen()),
      GoRoute(
        path: '/store-profile/:id',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => PublicStoreProfileScreen(
          sellerId: state.pathParameters['id'] ?? '',
          initialTab: switch (state.uri.queryParameters['tab']) { 'videos' => 1, 'reviews' => 2, 'about' => 3, _ => 0 },
        ),
      ),
      GoRoute(path: '/notifications', parentNavigatorKey: rootNavigatorKey, builder: (context, state) => const NotificationHistoryScreen()),
      GoRoute(path: '/reviews/leave/:orderId', parentNavigatorKey: rootNavigatorKey, builder: (context, state) => LeaveReviewScreen(orderId: state.pathParameters['orderId'] ?? '')),
      GoRoute(path: '/reviews/my-reviews', parentNavigatorKey: rootNavigatorKey, builder: (context, state) => const MyReviewsScreen()),
      GoRoute(
        path: '/offers',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const StorePausedGate(
          title: 'Mis ofertas',
          explanation: 'Activa tu plan para gestionar tus ofertas y promociones.',
          child: MyOffersScreen(),
        ),
        routes: [
          GoRoute(
            path: 'create',
            parentNavigatorKey: rootNavigatorKey,
            builder: (context, state) => StorePausedGate(
              title: 'Nueva oferta',
              explanation: 'Activa tu plan para publicar ofertas.',
              child: CreateOfferScreen(initialProductId: state.extra as String?),
            ),
          ),
        ],
      ),
      GoRoute(path: '/admin', parentNavigatorKey: rootNavigatorKey, builder: (context, state) => const AdminDashboardScreen()),
      GoRoute(
        path: '/admin/daily-users',
        parentNavigatorKey: rootNavigatorKey,
        builder: (_, _) => const AdminDailyUsersScreen(),
      ),

      GoRoute(
        path: '/purchases',
        parentNavigatorKey: rootNavigatorKey,
        builder: (_, _) => const MyPurchasesScreen(),
      ),
      ShellRoute(
        navigatorKey: shellNavigatorKey,
        observers: [UnfocusOnPushObserver()],
        builder: (context, state, child) {
          return MainScaffold(child: child);
        },
        routes: [
          GoRoute(
            path: '/home',
            pageBuilder: (context, state) => _tab(state, const HomeCatalogScreen()),
          ),
          GoRoute(
            path: '/chat',
            pageBuilder: (context, state) => _tab(state, const ChatScreen()),
            routes: [
              GoRoute(
                path: 'conversation/:id',
                parentNavigatorKey: rootNavigatorKey,
                builder: (context, state) {
                  final id = state.pathParameters['id'] ?? '';
                  final shopName = state.extra as String? ?? 'Tienda';
                  return ConversationScreen(chatId: id, shopName: shopName);
                },
              ),
            ],
          ),
          // Buyer specific routes

          GoRoute(
            path: '/saved',
            pageBuilder: (context, state) => _tab(state, const SavedScreen()),
          ),
          GoRoute(
            path: '/profile',
            pageBuilder: (context, state) => _tab(state, const AccountScreen()),
          ),
          // Seller specific routes
          if (!AppFeatures.paymentsEnabled)
            GoRoute(
              path: '/store/products',
              pageBuilder: (_, state) => _tab(state, const MyProductsScreen()),
            ),
          GoRoute(
            path: '/sales',
            pageBuilder: (context, state) => _tab(state, const MySalesScreen()),
          ),
          GoRoute(
            path: '/store',
            pageBuilder: (context, state) => _tab(state, const MyProductsScreen()),
            routes: [
              GoRoute(
                path: 'verify-identity',
                parentNavigatorKey: rootNavigatorKey,
                builder: (context, state) => const IdentityScreen(fromStoreSetup: true),
              ),
            ],
          ),
          // Repartidor
          GoRoute(
            path: '/rider',
            pageBuilder: (context, state) => _tab(state, const RiderHomeScreen()),
          ),
          GoRoute(
            path: '/rider/shipments',
            pageBuilder: (context, state) => _tab(state, const RiderShipmentsScreen()),
          ),
          // v4: repartidor estándar (rutas) y operador del depósito.
          GoRoute(
            path: '/rider/runs',
            pageBuilder: (context, state) => _tab(state, const RiderRunsScreen()),
          ),
          // Ganancias del repartidor (`GET /delivery/me/earnings`).
          GoRoute(
            path: '/rider/earnings',
            pageBuilder: (context, state) => _tab(state, const RiderEarningsScreen()),
          ),
          GoRoute(
            path: '/warehouse',
            pageBuilder: (context, state) => _tab(state, const WarehouseScreen()),
          ),
          // Encargado
          GoRoute(
            path: '/manager/performance',
            pageBuilder: (context, state) => _tab(state, const MyPerformanceScreen()),
          ),
        ],
      ),
    ],
  );
  final binding = WidgetsBinding.instance;
  final contentLinks = _ContentLinkObserver(router);
  binding.addObserver(contentLinks);
  ref.onDispose(() => binding.removeObserver(contentLinks));

  if (canReceiveSharedVideos) {
    String location() => router.routerDelegate.currentConfiguration.uri.path;
    bool atLogin(String path) => path.startsWith('/auth/') || path == '/reset-password';
    final service = SharedVideoService(
      auth: () => authListenable.value,
      isReady: () {
        final path = location();
        return rootNavigatorKey.currentState != null &&
            path.isNotEmpty &&
            path != '/splash' &&
            !(authListenable.value is AuthAuthenticated &&
                const ['/auth/login', '/auth/register', '/auth/2fa-verification'].contains(path));
      },
      login: () {
        if (!atLogin(location())) router.go('/auth/login');
      },
      openUpload: (video) => Future.any<void>([
        router.push<void>('/store/videos', extra: video),
        video.sheetClosed,
      ]),
    );
    var wasAtLogin = atLogin(location());
    void onNavigation() {
      final isAtLogin = atLogin(location());
      if (wasAtLogin && !isAtLogin) service.cancelLogin();
      wasAtLogin = isAtLogin;
      scheduleMicrotask(service.resume);
    }

    router.routerDelegate.addListener(onNavigation);
    ref.listen(authProvider, (_, _) => scheduleMicrotask(service.resume));
    ref.onDispose(() {
      router.routerDelegate.removeListener(onNavigation);
      service.dispose();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(service.start()));
  }
  return router;
});


/// Al abrir otra pantalla se suelta el foco del campo de texto. Si no, al
/// volver Flutter lo restaura y el teclado se abre solo (buscador de la
/// portada al volver de un producto, nombre de la dirección al volver del
/// mapa; prueba 29-10).
class UnfocusOnPushObserver extends NavigatorObserver {
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is PageRoute) FocusManager.instance.primaryFocus?.unfocus();
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is PageRoute) FocusManager.instance.primaryFocus?.unfocus();
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is PageRoute) FocusManager.instance.primaryFocus?.unfocus();
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    if (newRoute is PageRoute) FocusManager.instance.primaryFocus?.unfocus();
  }
}
