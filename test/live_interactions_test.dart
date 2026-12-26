import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jota_store/core/auth/auth_provider.dart';
import 'package:jota_store/core/config/app_env.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:jota_store/features/lives/presentation/seller/live_host_chat.dart';
import 'package:jota_store/features/lives/presentation/widgets/live_glass.dart';
import 'package:jota_store/core/auth/auth_state.dart';
import 'package:jota_store/core/error/app_exception.dart';
import 'package:jota_store/core/network/api/lives_api.dart';
import 'package:jota_store/features/lives/domain/live_room_event.dart';
import 'package:jota_store/features/lives/presentation/seller/live_activity_toasts.dart';
import 'package:jota_store/features/lives/presentation/seller/live_blocked_words.dart';
import 'package:jota_store/features/lives/presentation/widgets/live_chat.dart';
import 'package:jota_store/features/lives/presentation/widgets/live_comment_actions.dart';

class _Guest extends AuthNotifier {
  _Guest(super.ref);

  @override
  Future<void> checkAuthStatus() async {
    state = AuthUnauthenticated();
  }
}

class _Words extends Fake implements LivesApi {
  bool missing = false;
  bool hasStore = true;
  @override
  Future<Map<String, dynamic>> participant(String liveId, String userId) async {
    if (missing) throw ServerException('No disponible', statusCode: 404);
    return {
      'userId': userId,
      'name': 'Ana Quispe',
      'memberSince': '2024-01-01',
      'followingCount': 17,
      'isFollowing': true,
      'followersCount': 12,
      if (hasStore) 'store': {
        'storeName': 'Tejidos Sajama',
        'followersCount': 32,
        'city': 'Oruro',
        'productsCount': 14,
      },
    };
  }

  List<String> words = ['prueba'];

  @override
  Future<List<String>> blockedWords() async {
    if (missing) throw ServerException('No disponible', statusCode: 404);
    return words;
  }

  @override
  Future<void> saveBlockedWords(List<String> next) async {
    words = next;
  }
}

void main() {
  test('el evento de desanclaje del servidor limpia el comentario', () {
    final event = LiveRoomEvent.decode('comment.unpinned', {}, viewer: true);
    expect((event as LiveCommentPinned).comment, isNull);
  });
  testWidgets('perfil de vendedor usa la tienda del comentario', (
    tester,
  ) async {
    final seller =
        (LiveRoomEvent.decode('comment.new', {
                  'user': {'userId': 'v', 'sellerId': 's', 'name': 'Tienda'},
                })
                as LiveCommentAdded)
            .comment;
    String? opened;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [authProvider.overrideWith(_Guest.new)],
        child: MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => LiveComments(
                [seller],
                profile: (c) =>
                    showLiveProfile(context, c, 'host', (id) => opened = id),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byType(LiveAvatar));
    await tester.pumpAndSettle();
    expect(find.text('Seguir tienda'), findsOneWidget);
    await tester.tap(find.text('Ver tienda'));
    await tester.pumpAndSettle();
    expect(opened, 's');
  });

  test('el autor no puede reportarse', () {
    final previous = Session.userId;
    addTearDown(() => Session.userId = previous);
    Session.userId = 'user_1';
    final own =
        (LiveRoomEvent.decode('comment.new', {
                  'user': {'userId': 'user_1'},
                })
                as LiveCommentAdded)
            .comment;
    expect(ownLiveComment(own), isTrue);
    expect(liveCommentActions(own).map((action) => action.$1), ['reply']);
  });
  final comment =
      (LiveRoomEvent.decode('comment.new', {
                'id': 'c',
                'user': {'userId': 'ana', 'name': 'Ana'},
                'text': 'Sí',
                'replyTo': {'commentId': 'p', 'name': 'José', 'text': '¿Azul?'},
              })
              as LiveCommentAdded)
          .comment;

  test('anclar y desanclar son acciones exclusivas del emisor', () {
    expect(liveCommentActions(comment).map((a) => a.$2), [
      'Responder',
      'Reportar',
    ]);
    expect(liveCommentActions(comment, owner: true).last.$2, 'Anclar');
    expect(
      liveCommentActions(comment, owner: true, pinned: true).last.$2,
      'Desanclar',
    );
    expect(
      (LiveRoomEvent.decode('comment.new', {}) as LiveCommentAdded)
          .comment
          .replyTo,
      isNull,
    );
  });

  testWidgets(
    'el comprador puede abrir el perfil de quien comenta en el live',
    (tester) async {
      String? opened;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [authProvider.overrideWith(_Guest.new)],
          child: MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => LiveComments(
                  [comment],
                  profile: (c) => showLiveProfile(
                    context,
                    c,
                    'tienda',
                    (_) => fail('Tienda'),
                    openPerson: (id) => opened = id,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      expect(find.text('↪ José: ¿Azul?'), findsOneWidget);
      await tester.tap(find.byType(LiveAvatar));
      await tester.pumpAndSettle();
      expect(find.text('Ana'), findsOneWidget);
      expect(find.text('Ver tienda'), findsNothing);
      expect(find.text('Seguir tienda'), findsNothing);
      expect(find.text('Seguir'), findsOneWidget);
      await tester.tap(find.text('Ver perfil'));
      await tester.pumpAndSettle();
      expect(opened, comment.userId);
    },
  );

  testWidgets('quien transmite puede seguir a la persona desde el live sin abrir su perfil', (tester) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [authProvider.overrideWith(_Guest.new)],
      child: MaterialApp(home: Scaffold(body: Builder(
        builder: (context) => TextButton(
          onPressed: () => showLiveProfile(context, comment, 'tienda', (_) => fail('Tienda')),
          child: const Text('Abrir participante'),
        ),
      ))),
    ));
    await tester.tap(find.text('Abrir participante'));
    await tester.pumpAndSettle();
    expect(find.text('Seguir'), findsOneWidget);
    expect(find.text('Ver perfil'), findsNothing);
  });

  testWidgets('perfil del live reintenta y muestra datos públicos', (
    tester,
  ) async {
    final wasMock = AppEnv.useMock;
    SharedPreferences.setMockInitialValues({'app_demo_mode': false});
    AppEnv.load(await SharedPreferences.getInstance());
    addTearDown(() async {
      SharedPreferences.setMockInitialValues({'app_demo_mode': wasMock});
      AppEnv.load(await SharedPreferences.getInstance());
    });
    final api = _Words()..missing = true;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [livesApiProvider.overrideWithValue(api)],
        child: MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showLiveProfile(
                  context,
                  comment,
                  null,
                  (_) {},
                  liveId: 'sala',
                ),
                child: const Text('Perfil'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Perfil'));
    await tester.pumpAndSettle();
    api.missing = false;
    await tester.tap(find.text('Reintentar'));
    await tester.pumpAndSettle();
    expect(find.text('32 seguidores · 17 seguidos'), findsOneWidget);
    expect(find.textContaining('Miembro desde'), findsOneWidget);
    expect(find.text('Tejidos Sajama'), findsOneWidget);
    Navigator.of(tester.element(find.text('Tejidos Sajama'))).pop();
    await tester.pumpAndSettle();
    api.hasStore = false;
    await tester.tap(find.text('Perfil'));
    await tester.pumpAndSettle();
    expect(find.text('12 seguidores'), findsOneWidget);
    expect(find.text('Siguiendo'), findsOneWidget);
  });

  testWidgets(
    'anclar está visible sin pulsación larga y el chat no tiene máscara',
    (tester) async {
      String? selected;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: LiveHostChat(
              comments: [comment],
              pinned: null,
              canComment: false,
              send: (_) async => false,
              moderate: (_) {},
              pin: (c) => selected = c.id,
            ),
          ),
        ),
      );
      await tester.tap(find.byTooltip('Anclar'));
      expect(selected, comment.id);
      expect(
        find.byType(LiveGlass),
        findsOneWidget,
      ); // Solo el campo de entrada.
      await tester.pumpWidget(
        MaterialApp(home: Scaffold(body: LiveComments([comment]))),
      );
      expect(find.byType(LiveGlass), findsNothing);
      expect(find.byType(ShaderMask), findsNothing);
    },
  );

  testWidgets('se puede cancelar la respuesta', (tester) async {
    final input = TextEditingController();
    addTearDown(input.dispose);
    var cancelled = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LiveChatInput(
            controller: input,
            send: () {},
            hint: 'Comentar',
            reply: comment,
            cancelReply: () => cancelled = true,
          ),
        ),
      ),
    );
    expect(find.text('Respondiendo a Ana'), findsOneWidget);
    await tester.tap(find.byTooltip('Cancelar respuesta'));
    expect(cancelled, isTrue);
  });

  testWidgets('reportar requiere confirmación y muestra el resultado', (
    tester,
  ) async {
    var sent = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () =>
                  reportLiveComment(context, comment, (id, reason) async {
                    expect(id, 'c');
                    expect(reason, 'Spam');
                    sent = true;
                    return (ok: true, id: id, error: null);
                  }),
              child: const Text('Abrir'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Spam'));
    await tester.pumpAndSettle();
    expect(sent, isFalse);
    await tester.tap(find.text('Reportar'));
    await tester.pumpAndSettle();
    expect(sent, isTrue);
    expect(find.text('Reporte enviado.'), findsOneWidget);
  });

  testWidgets('los avisos se muestran de uno en uno', (tester) async {
    final stream = StreamController<LiveActivityBatch>();
    addTearDown(stream.close);
    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: LiveActivityToasts(stream.stream))),
    );
    stream.add(
      LiveRoomEvent.decode('activity.batch', {
            'likes': {
              'total': 14,
              'users': [
                {'name': 'Ana', 'count': 13},
                {'name': 'Eva'},
              ],
            },
            'shares': {
              'total': 1,
              'users': [
                {'name': 'Luis'},
              ],
            },
          })
          as LiveActivityBatch,
    );
    await tester.pump();
    await tester.pump();
    expect(find.text('Ana y 1 más dieron like'), findsOneWidget);
    expect(find.text('Luis compartió tu live'), findsNothing);
    await tester.pump(const Duration(milliseconds: 2200));
    expect(find.text('Luis compartió tu live'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 2200));
    expect(find.byType(LiveAvatar), findsNothing);
  });

  for (final missing in [false, true]) {
    testWidgets('palabras bloqueadas, servidor antiguo: $missing', (
      tester,
    ) async {
      final api = _Words()..missing = missing;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [livesApiProvider.overrideWithValue(api)],
          child: const MaterialApp(home: Scaffold(body: LiveBlockedWords())),
        ),
      );
      await tester.pumpAndSettle();
      final title = find.text('Palabras bloqueadas del chat');
      if (missing) {
        expect(title, findsNothing);
        return;
      }
      await tester.tap(title);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '  acción  ');
      await tester.tap(find.byTooltip('Agregar palabra'));
      await tester.pumpAndSettle();
      expect(api.words, ['prueba', 'acción']);
      tester.widget<InputChip>(find.byType(InputChip).first).onDeleted!();
      await tester.pumpAndSettle();
      expect(api.words, ['acción']);
    });
  }
}
