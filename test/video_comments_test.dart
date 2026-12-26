import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:jota_store/core/auth/auth_provider.dart';
import 'package:jota_store/core/auth/auth_state.dart';
import 'package:jota_store/core/error/app_exception.dart';
import 'package:jota_store/core/network/api/support_api.dart';
import 'package:jota_store/core/network/api_client.dart';
import 'package:jota_store/core/network/dto/dto.dart';
import 'package:jota_store/core/network/dto/live_programming.dart';
import 'package:jota_store/core/widgets/skeleton.dart';
import 'package:jota_store/features/lives/application/live_discovery.dart';
import 'package:jota_store/features/videos/application/videos_providers.dart';
import 'package:jota_store/features/videos/data/video_models.dart';
import 'package:jota_store/features/videos/data/videos_api.dart';
import 'package:jota_store/features/videos/data/videos_repository.dart';
import 'package:jota_store/features/videos/presentation/video_player_screen.dart';

class _Auth extends AuthNotifier {
  _Auth(super.ref, this.signedIn);

  final bool signedIn;

  @override
  Future<void> checkAuthStatus() async {
    state = signedIn ? AuthAuthenticated(roles: ['BUYER']) : AuthUnauthenticated();
  }
}

Map<String, dynamic> _json(String id, String text, {bool mine = false, bool creator = false, bool canDelete = false, String? sellerId}) => {
  'id': id,
  'text': text,
  'createdAt': DateTime.now().toIso8601String(),
  'isMine': mine,
  'isCreator': creator,
  'canDelete': canDelete,
  'author': {
    'userId': mine ? 'yo' : 'ana',
    'name': mine ? 'Yo' : 'Ana',
    'sellerId': sellerId,
  },
};

class _Repository extends MockVideosRepository {
  final cursors = <String?>[];
  final posts = <String>[];
  final deletions = <String>[];
  Future<VideoCommentPage> Function(String?) page = (_) async => const VideoCommentPage(items: []);
  Object? sendError;

  @override
  Future<VideoCommentPage> comments(String id, {String? cursor}) {
    cursors.add(cursor);
    return page(cursor);
  }

  @override
  Future<VideoComment> addComment(String id, String text) async {
    posts.add(text);
    if (sendError case final error?) throw error;
    return VideoComment.fromJson(_json('nuevo', text, mine: true, canDelete: true));
  }

  @override
  Future<void> deleteComment(String id, String commentId) async => deletions.add(commentId);
}

class _Support extends Fake implements SupportApi {
  final reports = <CreateReportDto>[];

  @override
  Future<void> createReport(CreateReportDto body) async => reports.add(body);
}

Future<GoRouter> _open(WidgetTester tester, _Repository repository, {bool signedIn = true, SupportApi? support}) async {
  final video = StoreVideo.fromJson({
    'id': 'clip',
    'status': 'READY',
    'authorType': 'BUYER',
    'author': {'userId': 'ana', 'name': 'Ana del video'},
    'commentsCount': 2,
  });
  Widget playback(BuildContext context, GoRouterState state) => Scaffold(body: VideoPlaybackPage(
    video: video,
    controller: null,
    ready: null,
    controllerError: true,
    paused: false,
    onTap: () {},
    onRetry: () {},
  ));
  final router = GoRouter(routes: [
    GoRoute(path: '/', builder: playback),
    GoRoute(path: '/videos/clip', builder: playback),
    GoRoute(path: '/videos/author/:id', builder: (_, state) => Scaffold(body: Text('Perfil ${state.pathParameters['id']}'))),
    GoRoute(path: '/store-profile/:id', builder: (_, state) => Scaffold(body: Text('Tienda ${state.pathParameters['id']}'))),
  ]);
  addTearDown(router.dispose);
  await tester.pumpWidget(ProviderScope(
    overrides: [
      authProvider.overrideWith((ref) => _Auth(ref, signedIn)),
      if (support != null) supportApiProvider.overrideWithValue(support),
      publicVideosRepositoryProvider.overrideWithValue(repository),
      personFollowMutationProvider.overrideWithValue((id, next) async => FollowStatusDto(next.isFollowing, 5)),
    ],
    child: MaterialApp.router(routerConfig: router),
  ));
  await tester.tap(find.byTooltip('Comentarios'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 350));
  return router;
}

Future<void> _write(WidgetTester tester, String text) async {
  await tester.enterText(find.byType(TextField), text);
  await tester.pump();
  await tester.tap(find.byTooltip('Enviar comentario'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('muestra skeleton, comentarios completos y paginación en orden', (tester) async {
    final first = Completer<VideoCommentPage>();
    const fullText = 'Este comentario tiene una primera línea.\nY una segunda línea que se debe mostrar completa.';
    final repository = _Repository()..page = (cursor) => cursor == null
        ? first.future
        : Future.value(VideoCommentPage(items: [VideoComment.fromJson(_json('2', 'Comentario anterior'))]));
    await _open(tester, repository);
    expect(find.byType(SkeletonBox), findsWidgets);
    first.complete(VideoCommentPage(
      items: [VideoComment.fromJson(_json('1', fullText, creator: true))],
      nextCursor: 'otra-página',
    ));
    await tester.pumpAndSettle();
    expect(find.text(fullText), findsOneWidget);
    expect(tester.widget<Text>(find.text(fullText)).maxLines, isNull);
    expect(find.textContaining('Creador'), findsOneWidget);
    await tester.tap(find.text('Ver más comentarios'));
    await tester.pumpAndSettle();
    expect(repository.cursors, [null, 'otra-página']);
    expect(tester.getTopLeft(find.text(fullText)).dy, lessThan(tester.getTopLeft(find.text('Comentario anterior')).dy));
  });

  testWidgets('reintenta la carga y muestra la lista vacía', (tester) async {
    final repository = _Repository();
    repository.page = (_) async {
      if (repository.cursors.length == 1) throw NetworkException('Sin conexión');
      return const VideoCommentPage(items: []);
    };
    await _open(tester, repository);
    await tester.pumpAndSettle();
    expect(find.text('Sin conexión'), findsOneWidget);
    await tester.tap(find.text('Reintentar'));
    await tester.pumpAndSettle();
    expect(find.text('Aún no hay comentarios'), findsOneWidget);
  });

  testWidgets('envía, elimina con permiso de creador y sincroniza dos overlays', (tester) async {
    final repository = _Repository()..page = (_) async => VideoCommentPage(
      items: [VideoComment.fromJson(_json('ajeno', 'Mensaje ajeno', canDelete: true))],
    );
    final router = await _open(tester, repository);
    await _write(tester, 'Mensaje nuevo');
    expect(repository.posts, ['Mensaje nuevo']);
    expect(find.text('Mensaje nuevo'), findsOneWidget);
    expect(find.text('Comentarios (3)'), findsOneWidget);
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, isEmpty);
    await tester.tap(find.byTooltip('Opciones del comentario de Ana'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Eliminar'));
    await tester.pumpAndSettle();
    expect(find.text('¿Eliminar comentario?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Eliminar'));
    await tester.pumpAndSettle();
    expect(repository.deletions, ['ajeno']);
    expect(find.text('Mensaje ajeno'), findsNothing);
    expect(find.text('Comentarios (2)'), findsOneWidget);
    await tester.tap(find.byTooltip('Cerrar comentarios'));
    await tester.pumpAndSettle();
    expect(find.text('2'), findsOneWidget);
    unawaited(router.push<void>('/videos/clip'));
    await tester.pumpAndSettle();
    await _writeFromOverlay(tester, 'Otro mensaje');
    router.pop();
    await tester.pumpAndSettle();
    expect(find.text('3'), findsOneWidget);
  });

  testWidgets('conserva el borrador y presenta el mensaje del servidor', (tester) async {
    final repository = _Repository()..sendError = ValidationException('Evita compartir enlaces.');
    await _open(tester, repository);
    await _write(tester, 'Texto con enlace');
    expect(find.text('Evita compartir enlaces.'), findsOneWidget);
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, 'Texto con enlace');
    expect(find.text('Comentarios (2)'), findsOneWidget);
  });

  testWidgets('pide sesión y conserva el borrador al cancelar', (tester) async {
    final repository = _Repository();
    await _open(tester, repository, signedIn: false);
    await _write(tester, 'Mi borrador');
    expect(find.text('Inicia sesión para comentar.'), findsOneWidget);
    await tester.tap(find.text('Seguir mirando'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, 'Mi borrador');
    expect(repository.posts, isEmpty);
  });

  testWidgets('oculta eliminar sin permiso y quita todos los comentarios al bloquear', (tester) async {
    final repository = _Repository()..page = (_) async => VideoCommentPage(items: [
      VideoComment.fromJson(_json('1', 'Primero')),
      VideoComment.fromJson(_json('2', 'Segundo')),
    ]);
    await _open(tester, repository);
    await tester.tap(find.byTooltip('Opciones del comentario de Ana').first);
    await tester.pumpAndSettle();
    expect(find.text('Reportar'), findsOneWidget);
    expect(find.text('Eliminar'), findsNothing);
    await tester.tap(find.text('Bloquear'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Bloquear'));
    await tester.pumpAndSettle();
    expect(find.text('Primero'), findsNothing);
    expect(find.text('Segundo'), findsNothing);
  });

  testWidgets('reporta el video con la referencia del comentario elegido', (tester) async {
    final support = _Support();
    final repository = _Repository()..page = (_) async => VideoCommentPage(items: [
      VideoComment.fromJson(_json('comentario-7', 'Comentario de prueba')),
    ]);
    await _open(tester, repository, support: support);
    await tester.tap(find.byTooltip('Opciones del comentario de Ana'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reportar'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Spam').last);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Enviar reporte'));
    await tester.pumpAndSettle();
    expect(support.reports.single.toJson(), {
      'entityType': 'VIDEO',
      'relatedEntityId': 'clip',
      'reason': 'Comentario del video: comentario-7\nSPAM: ',
    });
  });

  testWidgets('sigue desde el comentario, comparte el estado y abre perfiles', (tester) async {
    final repository = _Repository()..page = (_) async => VideoCommentPage(items: [
      VideoComment.fromJson(_json('1', 'Un comentario')),
    ]);
    final router = await _open(tester, repository);
    Finder inSheet(String label) => find.descendant(
      of: find.byType(BottomSheet),
      matching: find.text(label),
    );
    await tester.tap(inSheet('Seguir'));
    await tester.pumpAndSettle();
    expect(inSheet('Siguiendo'), findsOneWidget);
    await tester.tap(find.text('Ana'));
    await tester.pumpAndSettle();
    expect(find.text('Perfil ana'), findsOneWidget);
    router.pop();
    await tester.pumpAndSettle();
    expect(find.text('Siguiendo'), findsOneWidget);

    repository.page = (_) async => VideoCommentPage(items: [
      VideoComment.fromJson(_json('2', 'Comentario de tienda', sellerId: 's1')),
    ]);
    await tester.tap(find.byTooltip('Comentarios'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ana'));
    await tester.pumpAndSettle();
    expect(find.text('Tienda s1'), findsOneWidget);
  });

  test('el repositorio real codifica identificadores y cursor y envía solo el texto', () async {
    final dio = Dio(BaseOptions(baseUrl: 'https://example.test'));
    addTearDown(dio.close);
    final requests = <RequestOptions>[];
    final json = _json('a/b', 'Comentario');
    dio.interceptors.add(InterceptorsWrapper(onRequest: (request, handler) {
      requests.add(request);
      handler.resolve(Response(requestOptions: request, data: switch (request.method) {
        'GET' => {'items': [json], 'nextCursor': 'otro'},
        'POST' => json,
        _ => {'deleted': true},
      }));
    }));
    final repository = ApiVideosRepository(VideosApi(ApiClient(dio)));
    final page = await repository.comments('video/1', cursor: '+/=');
    final comment = await repository.addComment('video/1', 'Comentario');
    await repository.deleteComment('video/1', comment.id);
    expect(page.nextCursor, 'otro');
    expect(page.items.single.author.name, 'Ana');
    expect(requests.map((request) => request.method), ['GET', 'POST', 'DELETE']);
    expect(requests.map((request) => request.path), [
      '/videos/video%2F1/comments', '/videos/video%2F1/comments', '/videos/video%2F1/comments/a%2Fb',
    ]);
    expect(requests.first.queryParameters, {'cursor': '+/='});
    expect(requests[1].data, {'text': 'Comentario'});
  });

  test('el cursor del mock sigue funcionando después de eliminar su comentario', () async {
    final repository = MockVideosRepository();
    const id = MockVideosRepository.demoBuyerId;
    for (var index = 0; index < 21; index++) {
      await repository.addComment(id, 'Mensaje $index');
    }
    final first = await repository.comments(id);
    expect(first.items, hasLength(20));
    expect(first.items.first.text, 'Mensaje 20');
    await repository.deleteComment(id, first.items.last.id);
    final second = await repository.comments(id, cursor: first.nextCursor);
    expect(second.items.single.text, 'Mensaje 0');
    expect((await repository.detail(id)).commentsCount, 20);
  });
}

Future<void> _writeFromOverlay(WidgetTester tester, String text) async {
  await tester.tap(find.byTooltip('Comentarios'));
  await tester.pumpAndSettle();
  await _write(tester, text);
  await tester.tap(find.byTooltip('Cerrar comentarios'));
  await tester.pumpAndSettle();
}
