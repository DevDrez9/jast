import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:jota_store/core/mock/mock_seeds.dart';
import 'package:jota_store/core/network/dto/lives.dart';
import 'package:jota_store/features/lives/application/live_room_controller.dart';
import 'package:jota_store/features/lives/application/seller_live_mock.dart';
import 'package:jota_store/features/lives/presentation/seller/live_form_screen.dart';
import 'package:jota_store/features/lives/presentation/seller/live_host_screen.dart';
import 'package:jota_store/features/lives/presentation/seller/live_prepare_screen.dart';
import 'package:jota_store/features/lives/presentation/seller/my_lives_screen.dart';

void main() {
  for (final size in [const Size(640, 360), const Size(932, 430)]) {
    testWidgets('El host en demo cabe a ${size.width} × ${size.height}', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final container = ProviderContainer();
      final seed = MockSeeds.lives.firstWhere(MockSeeds.ownsLive);
      final live = LiveDetailDto.fromJson({
        ...seed.toJson(),
        'status': 'SCHEDULED',
        'endedAt': null,
      });
      container.read(sellerLiveMockProvider).save(live);
      final provider = liveRoomProvider(live.id);
      final subscription = container.listen(provider, (_, _) {});
      var closed = false;
      void closeRoom() {
        if (closed) return;
        closed = true;
        subscription.close();
        container.dispose();
      }

      addTearDown(closeRoom);
      final controller = container.read(provider.notifier);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(home: LiveHostScreen(id: live.id)),
        ),
      );
      expect(await controller.startPublishing(), isNull);
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.text('Gestionar live'), findsOneWidget);
      expect(find.text('Finalizar live').hitTestable(), findsOneWidget);
      expect(find.byTooltip('Micrófono'), findsOneWidget);
      await tester.tap(find.byTooltip('Micrófono'));
      await tester.pump();
      expect(find.byTooltip('Mic. apagado'), findsOneWidget);
      await tester.tap(find.text('Regalos'));
      await tester.pump();
      expect(find.text('Últimos regalos'), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      closeRoom();
      await tester.pump(const Duration(seconds: 1));
    });
  }

  testWidgets('Mis lives muestra En vivo, Próximos y Terminados', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: MyLivesScreen())),
    );
    await tester.pump();
    expect(find.widgetWithText(Tab, 'En vivo'), findsOneWidget);
    expect(find.widgetWithText(Tab, 'Próximos'), findsOneWidget);
    expect(find.text('Programar live'), findsNothing);
    expect(find.widgetWithText(Tab, 'Terminados'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Iniciar live en demo guarda el catálogo y abre preparación', (
    tester,
  ) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    String? preparedId;
    final router = GoRouter(
      initialLocation: '/store/lives/new',
      routes: [
        GoRoute(
          path: '/store/lives/new',
          builder: (_, _) => const LiveFormScreen(),
        ),
        GoRoute(
          path: '/store/lives/:id/prepare',
          builder: (_, state) {
            preparedId = state.pathParameters['id'];
            return LivePrepareScreen(id: preparedId!);
          },
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Iniciar live'), findsOneWidget);
    expect(find.text('Live de TechZone Bolivia'), findsOneWidget);
    expect(find.text('Portada (opcional)'), findsOneWidget);
    expect(find.text('Elegir fecha y hora'), findsNothing);

    final firstProduct = find.byType(CheckboxListTile).first;
    await tester.ensureVisible(firstProduct);
    await tester.tap(firstProduct);
    await tester.pumpAndSettle();
    expect(find.text('Precio final en el live (opcional)'), findsOneWidget);
    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();

    expect(find.text('Preparar transmisión'), findsOneWidget);
    final live = container.read(sellerLiveMockProvider).detail(preparedId!);
    expect(live.scheduledAt, isNull);
    expect(live.products.single.livePrice, isNull);
    expect(tester.takeException(), isNull);
  });
}
