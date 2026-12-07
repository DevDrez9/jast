import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:jota_store/core/auth/auth_provider.dart';
import 'package:jota_store/core/auth/auth_state.dart';
import 'package:jota_store/core/config/app_features.dart';
import 'package:jota_store/core/constants/app_enums.dart';
import 'package:jota_store/core/providers/chat_provider.dart';
import 'package:jota_store/features/navigation/main_scaffold.dart';

class _SellerAuth extends AuthNotifier {
  _SellerAuth(super.ref);

  @override
  Future<void> checkAuthStatus() async {
    state = AuthAuthenticated(roles: ['SELLER'], activeRole: AppRole.seller);
  }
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
        child: MaterialApp.router(routerConfig: router),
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
  });
}
