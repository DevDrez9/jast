import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:jota_store/core/auth/auth_provider.dart';
import 'package:jota_store/core/auth/auth_state.dart';
import 'package:jota_store/features/navigation/main_scaffold.dart';

class _GuestAuth extends AuthNotifier {
  _GuestAuth(super.ref);

  @override
  Future<void> checkAuthStatus() async {
    state = AuthUnauthenticated();
  }
}

class _BuyerAuth extends AuthNotifier {
  _BuyerAuth(super.ref);

  @override
  Future<void> checkAuthStatus() async {
    state = AuthAuthenticated(roles: ['BUYER']);
  }
}

void _expectFloatingLivesButton(WidgetTester tester) {
  final bar = find.byType(BottomNavigationBar);
  final circle = find.ancestor(
    of: find.text('J'),
    matching: find.byWidgetPredicate(
      (widget) => widget is Material && widget.shape is CircleBorder,
    ),
  );
  expect(bar, findsOneWidget);
  expect(circle, findsOneWidget);
  final barTop = tester.getTopLeft(bar);
  final circleTop = tester.getTopLeft(circle);
  expect(barTop.dy - circleTop.dy, inInclusiveRange(14, 18));
  expect(tester.getCenter(circle).dx, tester.getCenter(bar).dx);
}

void main() {
  testWidgets('Menú comprador abre Lives y conserva la pestaña anterior', (
    tester,
  ) async {
    const labels = ['Inicio', 'Chats', 'Lives', 'Guardados', 'Mi perfil'];
    final router = GoRouter(
      initialLocation: '/saved',
      routes: [
        ShellRoute(
          builder: (_, _, child) => MainScaffold(child: child),
          routes: [
            GoRoute(
              path: '/saved',
              builder: (_, _) => const Text('Productos guardados'),
            ),
          ],
        ),
        GoRoute(
          path: '/lives',
          builder: (_, _) => const Scaffold(body: Text('Feed de lives')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [authProvider.overrideWith(_BuyerAuth.new)],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    for (final label in labels) {
      expect(find.text(label), findsOneWidget);
    }
    expect(
      labels.map((label) => tester.getCenter(find.text(label)).dx),
      orderedEquals(
        labels.map((label) => tester.getCenter(find.text(label)).dx).toList()
          ..sort(),
      ),
    );
    expect(find.text('Mis compras'), findsNothing);
    expect(find.text('J'), findsOneWidget);
    _expectFloatingLivesButton(tester);

    final barTop = tester.getTopLeft(find.byType(BottomNavigationBar)).dy;
    await tester.tapAt(Offset(tester.getCenter(find.text('J')).dx, barTop - 8));
    await tester.pumpAndSettle();
    expect(find.text('Feed de lives'), findsOneWidget);
    expect(find.text('Mi perfil'), findsNothing);

    router.pop();
    await tester.pumpAndSettle();
    expect(find.text('Productos guardados'), findsOneWidget);
    expect(
      tester.widget<BottomNavigationBar>(find.byType(BottomNavigationBar))
          .currentIndex,
      labels.indexOf('Guardados'),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Menú del invitado también muestra la J de Lives', (tester) async {
    const labels = ['Inicio', 'Lives', 'Ingresar'];
    final router = GoRouter(
      initialLocation: '/home',
      routes: [
        ShellRoute(
          builder: (_, _, child) => MainScaffold(child: child),
          routes: [
            GoRoute(path: '/home', builder: (_, _) => const Text('Catálogo')),
          ],
        ),
        GoRoute(
          path: '/lives',
          builder: (_, _) => const Scaffold(body: Text('Feed de lives')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [authProvider.overrideWith(_GuestAuth.new)],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    for (final label in labels) {
      expect(find.text(label), findsOneWidget);
    }
    final bar = find.byType(BottomNavigationBar);
    _expectFloatingLivesButton(tester);
    expect(
      tester.widget<BottomNavigationBar>(bar).items.map((item) => item.label),
      orderedEquals(labels),
    );
    expect(find.text('Mis compras'), findsNothing);
    expect(find.text('J'), findsOneWidget);
    await tester.tap(find.text('J'));
    await tester.pumpAndSettle();
    expect(find.text('Feed de lives'), findsOneWidget);

    router.pop();
    await tester.pumpAndSettle();
    expect(find.text('Catálogo'), findsOneWidget);
    expect(tester.widget<BottomNavigationBar>(bar).currentIndex, 0);

    await tester.tap(find.text('Lives'));
    await tester.pumpAndSettle();
    expect(find.text('Feed de lives'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
