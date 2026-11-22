import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jota_store/core/auth/auth_provider.dart';
import 'package:jota_store/core/auth/auth_state.dart';
import 'package:jota_store/core/mock/mock_seeds.dart';
import 'package:jota_store/core/network/dto/live_programming.dart';
import 'package:jota_store/features/lives/application/live_discovery.dart';
import 'package:jota_store/features/lives/application/live_programming.dart';
import 'package:jota_store/features/lives/application/live_room_controller.dart';
import 'package:jota_store/features/lives/domain/live_room_event.dart';
import 'package:jota_store/features/lives/presentation/seller/live_schedule_screen.dart';
import 'package:jota_store/features/lives/presentation/seller/seller_live_widgets.dart';
import 'package:jota_store/features/lives/presentation/widgets/follow_button.dart';
import 'package:jota_store/features/lives/presentation/widgets/live_catalog_panel.dart';
import 'package:jota_store/features/lives/presentation/widgets/live_glass.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Buyer extends AuthNotifier {
  _Buyer(super.ref);

  @override
  Future<void> checkAuthStatus() async {
    state = AuthAuthenticated(roles: ['BUYER']);
  }
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('Seguir actualiza de inmediato y revierte si falla la petición', (tester) async {
    final request = Completer<FollowStatusDto>();
    await tester.pumpWidget(ProviderScope(
      overrides: [
        authProvider.overrideWith(_Buyer.new),
        followStatusProvider('andes').overrideWith((ref) => const FollowStatusDto(false, 51)),
        followMutationProvider.overrideWithValue((id, next) {
          expect(id, 'andes');
          expect(next.isFollowing, isTrue);
          return request.future;
        }),
      ],
      child: const MaterialApp(home: Scaffold(body: FollowButton(sellerId: 'andes'))),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Seguir · 51'));
    await tester.pump();
    expect(find.text('Siguiendo · 52'), findsOneWidget);
    request.completeError(StateError('fail'));
    await tester.pump();
    expect(find.text('Seguir · 51'), findsOneWidget);
  });

  testWidgets('32 de 50 seguidores bloquean el formulario', (tester) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [
        sellerLiveEligibilityProvider.overrideWith((ref) =>
            LiveFollowerRequirementDto.fromJson({'followersCount': 32, 'required': 50})),
      ],
      child: const MaterialApp(home: Scaffold(
        body: SellerLiveGate(child: Text('Crear live')),
      )),
    ));
    await tester.pump();
    expect(find.text('32/50 seguidores'), findsOneWidget);
    expect(find.text('Crear live'), findsNothing);
    expect(tester.widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator)).value, .64);
  });

  testWidgets('El precio final actualiza el descuento', (tester) async {
    var price = '';
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: StatefulBuilder(
      builder: (context, setState) {
        return Column(children: [
          TextField(onChanged: (value) => setState(() => price = value)),
          Text(liveCatalogDiscount(price, 100) ?? ''),
        ]);
      },
    ))));
    await tester.enterText(find.byType(TextField), '75');
    await tester.pump();
    expect(find.text('25 % de descuento'), findsOneWidget);
    expect(liveCatalogPriceError('30000', 31000), isNull);
    expect(liveCatalogPriceError('30000,01', 31000), isNotNull);
    expect(liveCatalogPriceError('100', 100), isNotNull);
  });

  testWidgets('Los días del horario alternan selección ISO', (tester) async {
    var days = <int>{2};
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: StatefulBuilder(
      builder: (_, setState) => LiveWeekdayChips(
        days: days, onChanged: (next) => setState(() => days = next),
      ),
    ))));
    await tester.tap(find.text('Jueves'));
    await tester.pump();
    expect(days, {2, 4});
    await tester.tap(find.text('Martes'));
    await tester.pump();
    expect(days, {4});
  });

  testWidgets('El evento de stock muestra Reservado y desactiva Comprar', (tester) async {
    final live = MockSeeds.lives.first;
    final provider = liveRoomProvider(live.id);
    final container = ProviderContainer();
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MaterialApp(home: Scaffold(body: Consumer(builder: (_, ref, _) {
        final product = ref.watch(provider).catalog.firstOrNull;
        return LiveCatalogPanel(products: [if (product != null) product], view: (_) {}, buy: (_) {});
      }))),
    ));
    await tester.pump();
    final initial = container.read(provider).catalog.first;
    final controller = container.read(provider.notifier);
    final event = LiveRoomEvent.decode('live.product.stock', {
      'liveId': live.id, 'productId': initial.productId, 'stockAvailable': 0, 'reserved': 2,
    }) as LiveProductStock;
    controller.applyProductStock(event);
    await tester.pump();
    expect(find.text('Reservado'), findsOneWidget);
    final buy = tester.widget<LiveButton>(find.widgetWithText(LiveButton, 'Comprar'));
    expect(buy.onPressed, isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    container.dispose();
    await tester.pump();
  });
}
