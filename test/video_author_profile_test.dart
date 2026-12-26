import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:jota_store/core/auth/auth_provider.dart';
import 'package:jota_store/core/auth/auth_state.dart';
import 'package:jota_store/core/error/app_exception.dart';
import 'package:jota_store/core/network/api_client.dart';
import 'package:jota_store/core/providers/share_provider.dart';
import 'package:jota_store/core/widgets/skeleton.dart';
import 'package:jota_store/features/videos/application/videos_providers.dart';
import 'package:jota_store/features/videos/data/video_models.dart';
import 'package:jota_store/features/videos/data/videos_api.dart';
import 'package:jota_store/features/videos/data/videos_repository.dart';
import 'package:jota_store/features/videos/presentation/video_author_profile_screen.dart';

class _Session extends AuthNotifier {
  _Session(super.ref, this.signedIn);

  final bool signedIn;

  @override
  Future<void> checkAuthStatus() async {
    state = signedIn ? AuthAuthenticated(roles: ['BUYER']) : AuthUnauthenticated();
  }
}

class _AuthorRepository extends MockVideosRepository {
  _AuthorRepository({this.sellerId, this.count = 2}) : super(buyer: true);

  final String? sellerId;
  final int count;
  final cursors = <String?>[];
  final firstProfile = Completer<VideoAuthorProfile>();
  int profiles = 0;

  @override
  Future<VideoAuthorProfile> authorProfile(String userId) async {
    if (++profiles == 1) return firstProfile.future;
    return profile(userId);
  }

  VideoAuthorProfile profile(String userId) => VideoAuthorProfile.fromJson({
    'userId': userId,
    'name': 'Cuenta de prueba',
    'videosCount': count,
    'followersCount': 7,
    'sellerId': sellerId,
  });

  @override
  Future<VideoPage<StoreVideo>> authorVideos(String userId, {String? cursor}) async {
    cursors.add(cursor);
    final id = cursor == null ? 'uno' : 'dos';
    return VideoPage(
      items: [
        if (count > 0)
          StoreVideo.fromJson({
            'id': id,
            'status': 'READY',
            'authorType': 'BUYER',
            'caption': 'Video $id',
            'durationMs': cursor == null ? 12300 : 25000,
          }),
      ],
      nextCursor: count > 1 && cursor == null ? 'siguiente' : null,
    );
  }
}

void main() {
  const userId = MockVideosRepository.demoUserId;

  Future<GoRouter> open(WidgetTester tester, _AuthorRepository repository, {bool own = false}) async {
    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => const Scaffold(body: Text('Inicio'))),
        GoRoute(
          path: '/videos/author/:userId',
          builder: (_, state) => VideoAuthorProfileScreen(userId: state.pathParameters['userId']!),
        ),
        GoRoute(path: '/videos/:id', builder: (_, state) => Scaffold(body: Text('Detalle ${state.pathParameters['id']}'))),
        GoRoute(path: '/store-profile/:id', builder: (_, state) => Scaffold(body: Text('Tienda ${state.pathParameters['id']}'))),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(ProviderScope(
      retry: (_, _) => null,
      overrides: [
        authProvider.overrideWith((ref) => _Session(ref, own)),
        sessionScopeProvider.overrideWithValue(own ? userId : null),
        shareConfigProvider.overrideWith((ref) async => null),
        publicVideosRepositoryProvider.overrideWithValue(repository),
      ],
      child: MaterialApp.router(routerConfig: router),
    ));
    unawaited(router.push<void>('/videos/author/$userId'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    return router;
  }

  testWidgets('muestra carga, reintenta, pagina y abre el detalle', (tester) async {
    final semantics = tester.ensureSemantics();
    final repository = _AuthorRepository();
    await open(tester, repository);
    expect(find.byType(SkeletonBox), findsWidgets);
    repository.firstProfile.completeError(NetworkException('Sin conexión'));
    await tester.pumpAndSettle();
    expect(find.text('Sin conexión'), findsOneWidget);
    await tester.tap(find.text('Reintentar'));
    await tester.pumpAndSettle();
    expect(find.text('Cuenta de prueba'), findsOneWidget);
    expect(find.text('Comprador'), findsOneWidget);
    expect(find.text('2 videos'), findsOneWidget);
    expect(find.text('0:12'), findsOneWidget);
    expect(find.text('Seguir'), findsOneWidget);
    expect(find.text('7 seguidores'), findsOneWidget);

    await tester.tap(find.byTooltip('Más opciones'));
    await tester.pumpAndSettle();
    expect(find.text('Reportar'), findsOneWidget);
    expect(find.text('Bloquear'), findsOneWidget);
    Navigator.of(tester.element(find.text('Reportar'))).pop();
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.text('Ver más videos'), 200, scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ver más videos'));
    await tester.pumpAndSettle();
    expect(repository.cursors, [null, 'siguiente']);
    final tile = find.bySemanticsLabel(RegExp('Video dos'));
    await tester.ensureVisible(tile);
    await tester.pumpAndSettle();
    await tester.tap(tile);
    await tester.pumpAndSettle();
    expect(find.text('Detalle dos'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('el perfil propio vacío oculta las acciones de moderación', (tester) async {
    final repository = _AuthorRepository(count: 0);
    await open(tester, repository, own: true);
    repository.firstProfile.complete(repository.profile(userId));
    await tester.pumpAndSettle();
    expect(find.text('0 videos'), findsOneWidget);
    expect(find.text('7 seguidores'), findsOneWidget);
    expect(find.text('Seguir'), findsNothing);
    expect(find.text('Aún no hay videos', skipOffstage: false), findsOneWidget);
    expect(find.byTooltip('Más opciones'), findsNothing);
  });

  testWidgets('un perfil con tienda reemplaza la ruta sin consultar videos', (tester) async {
    final repository = _AuthorRepository(sellerId: 'tienda');
    final router = await open(tester, repository);
    repository.firstProfile.complete(repository.profile(userId));
    await tester.pumpAndSettle();
    expect(find.text('Tienda tienda'), findsOneWidget);
    expect(repository.cursors, isEmpty);
    router.pop();
    await tester.pumpAndSettle();
    expect(find.text('Inicio'), findsOneWidget);
  });

  test('el repositorio real usa el contrato y conserva el cursor', () async {
    final dio = Dio(BaseOptions(baseUrl: 'https://example.test'));
    addTearDown(dio.close);
    final calls = <RequestOptions>[];
    dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
      calls.add(options);
      handler.resolve(Response(
        requestOptions: options,
        data: calls.length == 1
            ? {'userId': 'autor/1', 'name': 'Ana', 'sellerId': null, 'videosCount': 2}
            : {'items': [
                {'id': 'uno', 'status': 'READY', 'authorType': 'BUYER', 'commentsCount': 7},
                {'id': 'dos', 'status': 'READY', 'authorType': 'BUYER'},
              ], 'nextCursor': 'otro'},
      ));
    }));
    final repository = ApiVideosRepository(VideosApi(ApiClient(dio)));
    final profile = await repository.authorProfile('autor/1');
    final page = await repository.authorVideos(profile.userId, cursor: 'a+b/');
    expect(profile.name, 'Ana');
    expect(profile.videosCount, 2);
    expect(calls.map((call) => call.method), everyElement('GET'));
    expect(calls.map((call) => call.path), ['/videos/authors/autor%2F1', '/videos/authors/autor%2F1/videos']);
    expect(calls.last.queryParameters, {'cursor': 'a+b/'});
    expect(page.nextCursor, 'otro');
    expect(page.items.map((video) => video.commentsCount), [7, 0]);
  });

  test('el mock solo expone videos publicados del comprador', () async {
    final buyer = MockVideosRepository(buyer: true, buyerName: 'Ana');
    await buyer.reserve();
    final buyerProfile = await buyer.authorProfile(userId);
    expect(buyerProfile.name, 'Ana');
    expect(buyerProfile.sellerId, isNull);
    expect(buyerProfile.videosCount, 0);
    expect((await buyer.authorVideos(userId)).items, isEmpty);
    await expectLater(buyer.authorProfile('desconocido'), throwsA(isA<ServerException>()));
    final seller = MockVideosRepository();
    expect((await seller.authorProfile(userId)).sellerId, isNotNull);
    expect((await seller.authorVideos(userId)).items, isEmpty);
  });
}
