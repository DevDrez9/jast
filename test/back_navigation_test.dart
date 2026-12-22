import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:jota_store/core/auth/auth_provider.dart';
import 'package:jota_store/core/auth/auth_state.dart';
import 'package:jota_store/core/config/app_features.dart';
import 'package:jota_store/core/constants/app_enums.dart';
import 'package:jota_store/core/providers/catalog_provider.dart';
import 'package:jota_store/core/providers/chat_provider.dart';
import 'package:jota_store/core/router/app_router.dart';
import 'package:jota_store/features/auth/presentation/screens/forgot_password_screen.dart';
import 'package:jota_store/features/auth/presentation/screens/reset_password_screen.dart';
import 'package:jota_store/features/catalog/presentation/screens/product_detail_screen.dart';
import 'package:jota_store/features/navigation/main_scaffold.dart';

class _SellerAuth extends AuthNotifier {
  _SellerAuth(super.ref);

  @override
  Future<void> checkAuthStatus() async {
    state = AuthAuthenticated(roles: ['SELLER'], activeRole: AppRole.seller);
  }
}

class _SignedOutAuth extends AuthNotifier {
  _SignedOutAuth(super.ref);

  @override
  Future<void> checkAuthStatus() async {
    state = AuthUnauthenticated();
  }
}

Future<GoRouter> _openForgotPassword(WidgetTester tester) async {
  final container = ProviderContainer(overrides: [
    authProvider.overrideWith(_SignedOutAuth.new),
    AppFeatures.sellerIdentityRequired.overrideWithValue(false),
    AppFeatures.deliveryEnabled.overrideWithValue(false),
    productByIdProvider('x').overrideWithValue(null),
    productDetailProvider('x').overrideWith((ref) async => null),
  ]);
  final router = container.read(routerProvider);
  addTearDown(() {
    container.dispose();
    router.dispose();
  });
  router.go('/auth/forgot-password');
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(
        routerDelegate: router.routerDelegate,
        routeInformationParser: router.routeInformationParser,
        routeInformationProvider: router.routeInformationProvider,
        backButtonDispatcher: container.read(appBackButtonDispatcherProvider),
      ),
    ),
  );
  await tester.pumpAndSettle();
  expect(find.byType(ForgotPasswordScreen), findsOneWidget);
  return router;
}

void main() {
  const exitMessage = 'Presiona atrás otra vez para salir';

  testWidgets('Atrás vuelve de Chats a Inicio y pide confirmar la salida', (
    tester,
  ) async {
    final platformCalls = <MethodCall>[];
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      platformCalls.add(call);
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    Iterable<MethodCall> exitCalls() =>
        platformCalls.where((call) => call.method == 'SystemNavigator.pop');

    final router = GoRouter(
      initialLocation: '/home',
      routes: [
        ShellRoute(
          builder: (_, _, child) => MainScaffold(child: child),
          routes: [
            GoRoute(
              path: '/home',
              builder: (_, _) => const Scaffold(body: Text('Contenido Inicio')),
            ),
            GoRoute(
              path: '/chat',
              builder: (_, _) => Scaffold(
                appBar: AppBar(),
                drawer: const Drawer(child: Text('Menú de Chats')),
                body: const Text('Contenido Chats'),
              ),
            ),
          ],
        ),
        GoRoute(
          path: '/detail',
          builder: (_, _) => const Scaffold(body: Text('Detalle')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWith(_SellerAuth.new),
          AppFeatures.deliveryEnabled.overrideWithValue(false),
          unreadChatsProvider.overrideWithValue(0),
        ],
        child: MaterialApp.router(
          routerDelegate: router.routerDelegate,
          routeInformationParser: router.routeInformationParser,
          routeInformationProvider: router.routeInformationProvider,
          backButtonDispatcher: AppBackButtonDispatcher(router, () => '/home'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    Future<void> back() async {
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
    }

    await tester.tap(find.text('Chats'));
    await tester.pumpAndSettle();
    expect(find.text('Contenido Chats'), findsOneWidget);

    router.push<void>('/detail');
    await tester.pumpAndSettle();
    expect(find.text('Detalle'), findsOneWidget);
    await back();
    expect(find.text('Contenido Chats'), findsOneWidget);

    final chatScaffold = find.byWidgetPredicate(
      (widget) => widget is Scaffold && widget.drawer != null,
    );
    tester.state<ScaffoldState>(chatScaffold).openDrawer();
    await tester.pumpAndSettle();
    expect(find.text('Menú de Chats'), findsOneWidget);
    await back();
    expect(find.text('Menú de Chats'), findsNothing);
    expect(find.text('Contenido Chats'), findsOneWidget);

    await back();
    expect(find.text('Contenido Inicio'), findsOneWidget);
    expect(find.text(exitMessage), findsNothing);
    expect(exitCalls(), isEmpty);

    await back();
    expect(find.text(exitMessage), findsOneWidget);
    expect(exitCalls(), isEmpty);

    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    await back();
    expect(find.text(exitMessage), findsOneWidget);
    expect(exitCalls(), isEmpty);

    await back();
    expect(exitCalls(), hasLength(1));

    router.go('/detail');
    await tester.pumpAndSettle();
    router.push<void>('/chat');
    await tester.pumpAndSettle();
    expect(find.text('Contenido Chats'), findsOneWidget);
    await back();
    expect(find.text('Detalle'), findsOneWidget);
    expect(exitCalls(), hasLength(1));

    await back();
    expect(find.text('Contenido Inicio'), findsOneWidget);
    expect(exitCalls(), hasLength(1));
  });

  testWidgets('El inicio del ADMIN permite salir sin volver a redirigir', (
    tester,
  ) async {
    final platformCalls = <MethodCall>[];
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      platformCalls.add(call);
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    final router = GoRouter(
      initialLocation: '/home',
      routes: [
        GoRoute(path: '/home', redirect: (_, _) => '/admin'),
        GoRoute(
          path: '/admin',
          builder: (_, _) => const Scaffold(body: Text('Inicio ADMIN')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(
      routerDelegate: router.routerDelegate,
      routeInformationParser: router.routeInformationParser,
      routeInformationProvider: router.routeInformationProvider,
      backButtonDispatcher: AppBackButtonDispatcher(router, () => '/admin'),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Inicio ADMIN'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(router.state.uri.path, '/admin');
    expect(
      platformCalls.where((call) => call.method == 'SystemNavigator.pop'),
      hasLength(1),
    );
  });

  testWidgets('Un enlace de producto apila el detalle una sola vez', (
    tester,
  ) async {
    final router = await _openForgotPassword(tester);

    await tester.binding.handlePushRoute('/p/x?origen=correo');
    await tester.pumpAndSettle();
    expect(find.byType(ProductDetailScreen), findsOneWidget);
    expect(router.state.uri.toString(), '/product/x?origen=correo');

    await tester.binding.handlePushRoute('/p/x?origen=correo');
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(ForgotPasswordScreen), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('El enlace de recuperación reemplaza la ruta y conserva el token', (
    tester,
  ) async {
    final router = await _openForgotPassword(tester);

    await tester.binding.handlePushRoute('/reset-password?token=a%2Bb');
    await tester.pumpAndSettle();
    final screen = tester.widget<ResetPasswordScreen>(
      find.byType(ResetPasswordScreen),
    );
    expect(screen.token, 'a+b');
    expect(router.state.uri.path, '/auth/reset-password');
    expect(router.canPop(), isFalse);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
