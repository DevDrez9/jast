import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jota_store/core/auth/auth_provider.dart';
import 'package:jota_store/core/auth/auth_state.dart';
import 'package:jota_store/core/mock/mock_seeds.dart';
import 'package:jota_store/core/network/dto/dto.dart';
import 'package:jota_store/features/lives/application/live_room_controller.dart';
import 'package:jota_store/features/lives/domain/live_room_event.dart';
import 'package:jota_store/features/lives/domain/live_room_state.dart';
import 'package:jota_store/features/lives/presentation/seller/live_host_manage.dart';
import 'package:jota_store/features/lives/presentation/widgets/live_buyer_overlay.dart';
import 'package:jota_store/features/lives/presentation/widgets/live_like_icon.dart';
import 'package:jota_store/features/lives/presentation/widgets/live_top_likers.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Guest extends AuthNotifier {
  _Guest(super.ref);

  @override
  Future<void> checkAuthStatus() async {
    state = AuthUnauthenticated();
  }
}

class _TestRoom extends LiveRoomController {
  _TestRoom(Ref ref, String id, {bool owner = false})
    : super(ref, id, Completer<LiveDetailDto>().future, (_) {}) {
    state = initialLiveRoomState.copyWith(isOwner: owner);
  }
}

Json _liker(int i) => {'userId': 'user-$i', 'name': 'Persona $i', 'count': 10 - i};

void _event(LiveRoomController controller, String name, Json payload) {
  controller.handleRoomEvent(
    LiveRoomEvent.decode(name, {'liveId': controller.liveId, ...payload})!,
  );
}

void main() {
  test('el ranking ignora entradas inválidas y conserva cinco en orden', () {
    final top = TopLiker.listFromJson([
      null,
      {..._liker(0), 'userId': ' '},
      {..._liker(0), 'name': 12},
      {..._liker(0), 'count': 0},
      {..._liker(0), 'count': 2.5},
      {..._liker(0), 'avatarUrl': false},
      for (var i = 1; i <= 6; i++) _liker(i),
    ]);

    expect(top.map((liker) => liker.name), [
      'Persona 1', 'Persona 2', 'Persona 3', 'Persona 4', 'Persona 5',
    ]);
    expect(top.first.avatarUrl, isNull);
    expect(top.first.count, 9);
    expect(() => top.clear(), throwsUnsupportedError);
    expect(TopLiker.listFromJson(null), isEmpty);
    expect(
      TopLiker.fromJson({..._liker(1), 'avatarUrl': 'https://example.com/a.png'})
          ?.avatarUrl,
      'https://example.com/a.png',
    );
  });

  test('el detalle lee el ranking final y admite el campo ausente', () {
    final json = MockSeeds.lives.first.toJson()..remove('topLikers');
    expect(LiveDetailDto.fromJson(json).topLikers, isEmpty);

    final detail = LiveDetailDto.fromJson({...json, 'topLikers': [_liker(1)]});
    expect(detail.topLikers.single.name, 'Persona 1');
    expect(LiveDetailDto.fromJson(detail.toJson()).topLikers.single.count, 9);
  });

  for (final owner in [false, true]) {
    test('el controller aplica el ranking al ${owner ? 'vendedor' : 'comprador'}', () {
      final provider = liveRoomProvider('live');
      final container = ProviderContainer.test(overrides: [
        provider.overrideWith((ref) => _TestRoom(ref, 'live', owner: owner)),
      ]);
      final subscription = container.listen(provider, (_, _) {});
      addTearDown(subscription.close);
      final controller = container.read(provider.notifier);

      _event(controller, 'live.state', {
        'topLikersVisible': false,
        'topLikers': [_liker(1)],
      });
      expect(container.read(provider).topLikers, hasLength(owner ? 1 : 0));

      _event(controller, 'likers.top', {'visible': true, 'top': [_liker(2)]});
      expect(container.read(provider).topLikersVisible, isTrue);
      expect(container.read(provider).topLikers.single.name, 'Persona 2');

      controller.handleRoomEvent(const LiveTopLikersVisibility('otro', false));
      expect(container.read(provider).topLikersVisible, isTrue);
      _event(controller, 'likers.visibility', {'visible': false});
      expect(container.read(provider).topLikersVisible, isFalse);
      expect(container.read(provider).topLikers, hasLength(owner ? 1 : 0));
    });
  }

  testWidgets('Gestionar live muestra el ranking y avisa si falla el cambio', (
    tester,
  ) async {
    final ack = Completer<String?>();
    bool? requestedVisibility;
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 310,
                height: 340,
                child: LiveHostManage(
                  id: 'live',
                  showGifts: false,
                  onTab: (_) {},
                  close: () {},
                  product: null,
                  editCatalog: null,
                  changeProduct: null,
                  pin: null,
                  gifts: const [],
                  topLikers: TopLiker.listFromJson([_liker(1)]),
                  topLikersVisible: false,
                  onTopLikersVisibility: (visible) {
                    requestedVisibility = visible;
                    return ack.future;
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
    expect(find.text('Top corazones'), findsOneWidget);
    expect(find.text('Persona 1'), findsOneWidget);
    expect(find.text('9'), findsOneWidget);
    expect(find.byType(LiveLikeIcon), findsOneWidget);
    expect(find.text('🥇'), findsOneWidget);

    final toggle = find.byType(Switch);
    await tester.tap(find.text('Mostrar a los espectadores'));
    await tester.pump();
    expect(requestedVisibility, isTrue);
    expect(tester.widget<Switch>(toggle).onChanged, isNull);
    ack.complete('El servidor rechazó el cambio');
    await tester.pumpAndSettle();
    expect(tester.widget<Switch>(toggle).value, isFalse);
    expect(find.text('El servidor rechazó el cambio'), findsOneWidget);
  });

  testWidgets('comprador ve el top compacto de solo texto en ambas orientaciones', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'buyer_live_gestures_seen': true,
    });
    final live = MockSeeds.lives.first;
    final provider = liveRoomProvider(live.id);
    final text = TextEditingController();
    addTearDown(text.dispose);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.binding.setSurfaceSize(const Size(390, 720));

    late LiveRoomController controller;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWith(_Guest.new),
          provider.overrideWith((ref) => _TestRoom(ref, live.id)),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: Consumer(
              builder: (context, ref, _) {
                final room = ref.watch(provider);
                controller = ref.read(provider.notifier);
                return LiveBuyerOverlay(
                  live: live,
                  room: room,
                  text: text,
                  showHint: false,
                  likes: 0,
                  exit: () {},
                  report: () {},
                  reportLive: () {},
                  share: () {},
                  like: () {},
                  send: () {},
                  login: (_) async => false,
                  coins: () {},
                  message: (_) {},
                  view: (_) {},
                  buy: (_) {},
                  consumeGift: (_) {},
                );
              },
            ),
          ),
        ),
      ),
    );

    final first = find.byTooltip('🥇 Persona 1');
    expect(first, findsNothing);
    _event(controller, 'likers.visibility', {'visible': true});
    await tester.pump();
    expect(first, findsNothing);
    _event(controller, 'likers.top', {
      'visible': true,
      'top': [for (var i = 1; i <= 5; i++) _liker(i)],
    });
    await tester.pump();
    expect(first, findsOneWidget);
    expect(find.byTooltip('🥉 Persona 3'), findsOneWidget);
    expect(find.byTooltip('4. Persona 4'), findsOneWidget);
    expect(find.byTooltip('5. Persona 5'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(LiveTopLikersCompact),
        matching: find.byType(LiveLikeIcon),
      ),
      findsNothing,
    );

    await tester.binding.setSurfaceSize(const Size(720, 390));
    await tester.pumpAndSettle();
    expect(find.byTooltip('5. Persona 5'), findsOneWidget);

    _event(controller, 'likers.visibility', {'visible': false});
    await tester.pumpAndSettle();
    expect(first, findsNothing);
    expect(tester.takeException(), isNull);
  });
}
